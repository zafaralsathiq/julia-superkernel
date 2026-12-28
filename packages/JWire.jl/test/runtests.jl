using JSON3
using StrictCore
using Test
using JWire

@testset "JWire" begin
    @testset "connection JSON parsing" begin
        raw = """
        {
            "ip": "127.0.0.1",
            "transport": "tcp",
            "signature_scheme": "hmac-sha256",
            "key": "secret-key",
            "shell_port": 50001,
            "iopub_port": 50002,
            "stdin_port": 50003,
            "control_port": 50004,
            "hb_port": 50005
        }
        """
        res = parse_connection_json(raw)
        @test is_ok(res)
        conn = unwrap(res)
        @test conn.shell_port == 50001
        @test conn.key == "secret-key"

        bad = parse_connection_json("{not valid json")
        @test is_err(bad)
        @test unwrap_err(bad).code == :invalid_connection
    end

    @testset "HMAC signing and framing round-trip" begin
        msg = WireMessage(
            [Vector{UInt8}(codeunits("id-1"))],
            """{"msg_id":"m1","msg_type":"kernel_info_request"}""",
            "{}",
            "{}",
            "{}",
        )
        # Independent Python hmac.new(b"test-key", digestmod=hashlib.sha256) vector
        expected_sig = "8c19d19338b7b1064e5c13e93aa4a680afdc424843f4d764431f370c0f216c99"
        @test sign_frames("test-key", msg.header_json, msg.parent_header_json, msg.metadata_json, msg.content_json) == expected_sig
        @test verify_signature("test-key", expected_sig, msg.header_json, msg.parent_header_json, msg.metadata_json, msg.content_json)

        frames = encode_wire_frames(msg, "test-key")
        @test String(copy(frames[3])) == expected_sig
        decoded = decode_wire_frames(frames, "test-key")
        @test is_ok(decoded)
        @test unwrap(decoded).header_json == msg.header_json

        # Wrong key rejected
        wrong_key = decode_wire_frames(frames, "wrong-key")
        @test is_err(wrong_key)
        @test unwrap_err(wrong_key).code == :bad_signature

        # Tampered content frame rejected
        tampered_frames = deepcopy(frames)
        tampered_frames[end] = Vector{UInt8}(codeunits("""{"tampered":true}"""))
        tampered = decode_wire_frames(tampered_frames, "test-key")
        @test is_err(tampered)
        @test unwrap_err(tampered).code == :bad_signature

        # Swapped header / parent_header rejected (order sensitivity)
        swapped = deepcopy(frames)
        swapped[4], swapped[5] = swapped[5], swapped[4]
        @test is_err(decode_wire_frames(swapped, "test-key"))

        # Missing delimiter & truncated frames
        @test unwrap_err(decode_wire_frames(frames[3:end], "test-key")).code == :missing_delimiter
        @test unwrap_err(decode_wire_frames(frames[1:5], "test-key")).code == :truncated_frame

        # Empty key disables authentication
        unsigned = encode_wire_frames(msg, "")
        @test isempty(unsigned[3])
        @test is_ok(decode_wire_frames(unsigned, ""))
        @test verify_signature("", "ignored", msg.header_json, msg.parent_header_json, msg.metadata_json, msg.content_json)
    end

    @testset "comm_open and comm_msg parent_header correlation" begin
        published = WireMessage[]
        replies = WireMessage[]
        opened = Ref("")
        received_parent = Ref("")

        callbacks = KernelCallbacks(
            (code, silent, emit_stream) -> (
                status = "ok",
                result_text = "42",
                error_name = "",
                error_value = "",
                traceback = String[],
            ),
            code -> "complete",
            (target, comm_id, data_json, ctx) -> begin
                opened[] = "$target:$comm_id"
                send_comm_event!(ctx, "refresh", Dict("variables" => Any[], "length" => 0, "version" => 1))
            end,
            (comm_id, data_json, ctx) -> begin
                received_parent[] = String(JSON3.read(ctx.parent_header_json).msg_id)
                send_comm_msg!(ctx, jsonrpc_result("rpc-1", Dict("ok" => true)))
            end,
            comm_id -> nothing,
            "banner",
            "1.12.7",
        )

        comm_targets = Dict{String,String}()
        ecount = Ref(0)

        open_msg = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"open-123","msg_type":"comm_open","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"c1","target_name":"positron.variables","data":{}}""",
        )
        res = dispatch_shell_message!(open_msg, "s1", ecount, comm_targets, callbacks, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(res) && unwrap(res) === false
        @test opened[] == "positron.variables:c1"

        comm_msgs = filter(m -> String(JSON3.read(m.header_json).msg_type) == "comm_msg", published)
        @test length(comm_msgs) == 1
        @test String(JSON3.read(comm_msgs[1].parent_header_json).msg_id) == "open-123"
        @test String(JSON3.read(comm_msgs[1].content_json).data.method) == "refresh"

        req_msg = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"req-456","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"c1","data":{"jsonrpc":"2.0","id":"rpc-1","method":"list","params":{}}}""",
        )
        res2 = dispatch_shell_message!(req_msg, "s1", ecount, comm_targets, callbacks, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(res2) && unwrap(res2) === false
        @test received_parent[] == "req-456"
    end

    @testset "execute_request and shutdown_request" begin
        published = WireMessage[]
        replies = WireMessage[]
        callbacks = KernelCallbacks(
            (code, silent, emit_stream) -> (
                status = "ok",
                result_text = "42",
                error_name = "",
                error_value = "",
                traceback = String[],
            ),
            code -> "complete",
            (args...) -> nothing,
            (args...) -> nothing,
            (args...) -> nothing,
            "banner",
            "1.12.7",
        )
        exec_msg = WireMessage(
            [Vector{UInt8}(codeunits("id-exec"))],
            """{"msg_id":"exec-1","msg_type":"execute_request","session":"s1"}""",
            "{}",
            "{}",
            """{"code":"x = 42","silent":false}""",
        )
        ecount = Ref(0)
        res = dispatch_shell_message!(exec_msg, "s1", ecount, Dict{String,String}(), callbacks, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(res) && unwrap(res) === false
        @test ecount[] == 1
        @test length(replies) == 1
        @test String(JSON3.read(replies[1].content_json).status) == "ok"

        shutdown_msg = WireMessage(
            [Vector{UInt8}(codeunits("id-sd"))],
            """{"msg_id":"sd-1","msg_type":"shutdown_request","session":"s1"}""",
            "{}",
            "{}",
            """{"restart":false}""",
        )
        res2 = dispatch_shell_message!(shutdown_msg, "s1", ecount, Dict{String,String}(), callbacks, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(res2) && unwrap(res2) === true
    end

    @testset "guaranteed busy -> idle lifecycle" begin
        status_events(msgs) = [
            (
                state = String(JSON3.read(m.content_json).execution_state),
                parent = String(JSON3.read(m.parent_header_json).msg_id),
            )
            for m in msgs if String(JSON3.read(m.header_json).msg_type) == "status"
        ]

        # Even when handler returns Err, busy and idle emit in exact order
        published_err_val = WireMessage[]
        ret = with_busy_idle(m -> push!(published_err_val, m), "s1", """{"msg_id":"err-val-1"}""") do
            Err{Bool,WireError}(WireError(:boom, "failed"))
        end
        @test is_err(ret)
        @test status_events(published_err_val) == [
            (state = "busy", parent = "err-val-1"),
            (state = "idle", parent = "err-val-1"),
        ]

        # When callback throws inside dispatch_shell_message!, typed Err returns AND idle emits
        published_throw = WireMessage[]
        throwing_cbs = KernelCallbacks(
            (args...) -> error("boom inside execute"),
            code -> "complete",
            (args...) -> nothing,
            (args...) -> nothing,
            (args...) -> nothing,
            "banner",
            "1.12.7",
        )
        exec_msg = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"boom-1","msg_type":"execute_request","session":"s1"}""",
            "{}",
            "{}",
            """{"code":"1+1","silent":false}""",
        )
        res = dispatch_shell_message!(exec_msg, "s1", Ref(0), Dict{String,String}(), throwing_cbs, _ -> nothing, m -> push!(published_throw, m))
        @test is_err(res)
        @test res isa Err{Bool,WireError}
        @test status_events(published_throw) == [
            (state = "busy", parent = "boom-1"),
            (state = "idle", parent = "boom-1"),
        ]
    end

    @testset "CommRegistry and comm_info_request" begin
        reg = CommRegistry()
        events = String[]
        published = WireMessage[]
        pub = m -> push!(published, m)

        register_comm_target!(reg, "positron.variables", CommHandler(
            (cid, data, ctx) -> push!(events, "open:$cid"),
            (cid, data, ctx) -> push!(events, "msg:$cid:$data"),
            cid -> push!(events, "close:$cid"),
        ))

        ctx_ok = CommContext("v1", "positron.variables", """{"msg_id":"o1"}""", "s1", pub)
        @test is_ok(route_comm_open!(reg, "positron.variables", "v1", "{}", ctx_ok))
        @test is_ok(route_comm_msg!(reg, "v1", """{"method":"list"}""", ctx_ok))
        @test comm_info_dict(reg) == Dict("v1" => Dict("target_name" => "positron.variables"))
        @test isempty(comm_info_dict(reg, "other.target"))

        # Unknown target sends comm_close and returns Err
        ctx_bad = CommContext("bad1", "nope", """{"msg_id":"o2"}""", "s1", pub)
        r_bad = route_comm_open!(reg, "nope", "bad1", "{}", ctx_bad)
        @test is_err(r_bad)
        @test unwrap_err(r_bad).code == :unknown_comm_target
        @test any(m -> String(JSON3.read(m.header_json).msg_type) == "comm_close" &&
                       String(JSON3.read(m.content_json).comm_id) == "bad1", published)

        # Unknown comm_id on comm_msg returns Err
        @test unwrap_err(route_comm_msg!(reg, "missing", "{}", ctx_bad)).code == :unknown_comm_id

        # Close is routed and idempotent
        @test is_ok(route_comm_close!(reg, "v1"))
        @test is_ok(route_comm_close!(reg, "v1"))
        @test events == ["open:v1", "msg:v1:{\"method\":\"list\"}", "close:v1"]

        # comm_info_request via dispatch_shell_message!
        replies = WireMessage[]
        cbs = KernelCallbacks((args...) -> (status="ok", result_text="", error_name="", error_value="", traceback=String[]), _ -> "complete", (args...) -> nothing, (args...) -> nothing, _ -> nothing, "b", "1.12.7")
        info_msg = WireMessage(Vector{UInt8}[], """{"msg_id":"ci-1","msg_type":"comm_info_request","session":"s1"}""", "{}", "{}", """{"target_name":"positron.variables"}""")
        r_info = dispatch_shell_message!(info_msg, "s1", Ref(0), Dict("v1" => "positron.variables", "p1" => "positron.plot"), cbs, m -> push!(replies, m), _ -> nothing)
        @test is_ok(r_info)
        @test length(replies) == 1
        comms = JSON3.read(replies[1].content_json).comms
        @test haskey(comms, :v1) && !haskey(comms, :p1)
    end

    @testset "control channel shutdown and interrupt" begin
        replies = WireMessage[]
        published = WireMessage[]
        interrupted = Ref(false)

        int_msg = WireMessage(
            [Vector{UInt8}(codeunits("ctl-id"))],
            """{"msg_id":"int-1","msg_type":"interrupt_request","session":"s1"}""",
            "{}",
            "{}",
            "{}",
        )
        r_int = dispatch_control_message!(int_msg, "s1", m -> push!(replies, m), m -> push!(published, m); on_interrupt = () -> (interrupted[] = true))
        @test is_ok(r_int) && unwrap(r_int) === false
        @test interrupted[] == true
        @test String(JSON3.read(replies[1].header_json).msg_type) == "interrupt_reply"
        @test String(JSON3.read(replies[1].content_json).status) == "ok"

        sd_msg = WireMessage(
            [Vector{UInt8}(codeunits("ctl-id"))],
            """{"msg_id":"sd-ctl-1","msg_type":"shutdown_request","session":"s1"}""",
            "{}",
            "{}",
            """{"restart":true}""",
        )
        r_sd = dispatch_control_message!(sd_msg, "s1", m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(r_sd) && unwrap(r_sd) === true
        @test String(JSON3.read(replies[2].header_json).msg_type) == "shutdown_reply"
        @test Bool(JSON3.read(replies[2].content_json).restart) === true
    end

    @testset "make_header uses injected ClockCap" begin
        hdr0 = JSON3.read(make_header("status", "s1"; msg_id = "m0", clock = SimClock(Int64(0))))
        @test hdr0.date == "1970-01-01T00:00:00.000Z"
        @test hdr0.msg_id == "m0"

        hdr1 = JSON3.read(make_header("status", "s1"; msg_id = "m1", clock = SimClock(Int64(1_700_000_000_123))))
        @test hdr1.date == "2023-11-14T22:13:20.123Z"
    end

    @testset "single outer exception edge (WireError)" begin
        # Malformed JSON never escapes as a raw exception
        r_conn = parse_connection_json("{{{not json")
        @test r_conn isa Err{ConnectionInfo,WireError}
        @test unwrap_err(r_conn).code == :invalid_connection

        r_rpc = parse_jsonrpc_frame("[1, 2, 3")
        @test is_err(r_rpc)
        @test unwrap_err(r_rpc).code == :invalid_jsonrpc

        cbs = KernelCallbacks((args...) -> (status="ok", result_text="", error_name="", error_value="", traceback=String[]), _ -> "complete", (args...) -> nothing, (args...) -> nothing, _ -> nothing, "b", "1.12.7")
        bad_header = WireMessage(Vector{UInt8}[], "{broken", "{}", "{}", "{}")
        r_disp = dispatch_shell_message!(bad_header, "s1", Ref(0), Dict{String,String}(), cbs, _ -> nothing, _ -> nothing)
        @test r_disp isa Err{Bool,WireError}
        @test unwrap_err(r_disp).code == :dispatch_error

        # Closed/terminated socket errors map specifically to :socket_closed
        r_closed = try_wire(:zmq_runtime_error) do
            error("Context was terminated (ETERM)")
        end
        @test is_err(r_closed)
        @test unwrap_err(r_closed).code == :socket_closed

        # Non-socket error preserves supplied code
        r_other = try_wire(:io_error) do
            error("disk full")
        end
        @test is_err(r_other)
        @test unwrap_err(r_other).code == :io_error
        @test occursin("disk full", unwrap_err(r_other).message)
    end

    @testset "end-to-end ZeroMQ loopback (shell + control + heartbeat)" begin
        Z = JWire.ZMQ
        function pick_free_ports(n::Int)::Vector{Int64}
            ctx_tmp = Z.Context()
            socks = [Z.Socket(ctx_tmp, Z.REP) for _ in 1:n]
            ports = Int64[]
            try
                for s in socks
                    Z.bind(s, "tcp://127.0.0.1:*")
                    ep = strip(String(s.last_endpoint), ['\0', ' ', '\r', '\n'])
                    push!(ports, parse(Int64, last(split(ep, ':'))))
                end
            finally
                foreach(close, socks)
                close(ctx_tmp)
            end
            return ports
        end

        function send_frames!(sock, frames::Vector{Vector{UInt8}})
            n = length(frames)
            for i in 1:n
                Z.send(sock, frames[i]; more = i < n)
            end
        end

        function recv_frames(sock)::Vector{Vector{UInt8}}
            out = Vector{Vector{UInt8}}()
            while true
                push!(out, Z.recv(sock, Vector{UInt8}))
                sock.rcvmore || break
            end
            return out
        end

        ports = pick_free_ports(5)
        key = "loopback-secret"
        conn = ConnectionInfo("127.0.0.1", "tcp", "hmac-sha256", key, ports[1], ports[2], ports[3], ports[4], ports[5])
        cbs = KernelCallbacks(
            (code, silent, emit_stream) -> (
                status = "ok",
                result_text = "2",
                error_name = "",
                error_value = "",
                traceback = String[],
            ),
            code -> (status = "complete", indent = ""),
            (args...) -> nothing,
            (args...) -> nothing,
            (args...) -> nothing,
            "loopback-banner",
            "1.12.7",
        )

        server_task = Threads.@spawn run_kernel(conn, cbs)
        sleep(0.15)

        ctx = Z.Context()
        shell = Z.Socket(ctx, Z.DEALER)
        control = Z.Socket(ctx, Z.DEALER)
        hb = Z.Socket(ctx, Z.REQ)
        try
            Z.connect(shell, "tcp://127.0.0.1:$(conn.shell_port)")
            Z.connect(control, "tcp://127.0.0.1:$(conn.control_port)")
            Z.connect(hb, "tcp://127.0.0.1:$(conn.hb_port)")

            # Heartbeat echo
            Z.send(hb, Vector{UInt8}(codeunits("hb-ping")))
            @test String(Z.recv(hb, Vector{UInt8})) == "hb-ping"

            # Signed kernel_info_request on shell
            ki_msg = WireMessage(
                Vector{UInt8}[],
                make_header("kernel_info_request", "s-loop"; msg_id = "ki-1", clock = SimClock(Int64(0))),
                "{}",
                "{}",
                "{}",
            )
            send_frames!(shell, encode_wire_frames(ki_msg, key))
            ki_reply = decode_wire_frames(recv_frames(shell), key)
            @test is_ok(ki_reply)
            @test String(JSON3.read(unwrap(ki_reply).header_json).msg_type) == "kernel_info_reply"
            @test String(JSON3.read(unwrap(ki_reply).content_json).status) == "ok"

            # Signed execute_request on shell
            ex_msg = WireMessage(
                Vector{UInt8}[],
                make_header("execute_request", "s-loop"; msg_id = "ex-1", clock = SimClock(Int64(1))),
                "{}",
                "{}",
                """{"code":"1 + 1","silent":false}""",
            )
            send_frames!(shell, encode_wire_frames(ex_msg, key))
            ex_reply = decode_wire_frames(recv_frames(shell), key)
            @test is_ok(ex_reply)
            @test String(JSON3.read(unwrap(ex_reply).header_json).msg_type) == "execute_reply"
            @test Int(JSON3.read(unwrap(ex_reply).content_json).execution_count) == 1

            # Signed shutdown_request on control terminates run_kernel cleanly
            sd_msg = WireMessage(
                Vector{UInt8}[],
                make_header("shutdown_request", "s-loop"; msg_id = "sd-1", clock = SimClock(Int64(2))),
                "{}",
                "{}",
                """{"restart":false}""",
            )
            send_frames!(control, encode_wire_frames(sd_msg, key))
            sd_reply = decode_wire_frames(recv_frames(control), key)
            @test is_ok(sd_reply)
            @test String(JSON3.read(unwrap(sd_reply).header_json).msg_type) == "shutdown_reply"
            @test Bool(JSON3.read(unwrap(sd_reply).content_json).restart) === false
        finally
            close(hb)
            close(control)
            close(shell)
            close(ctx)
        end

        srv_res = fetch(server_task)
        @test is_ok(srv_res)
    end
end
