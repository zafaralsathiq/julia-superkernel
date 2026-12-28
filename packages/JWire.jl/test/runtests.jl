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
        frames = encode_wire_frames(msg, "test-key")
        decoded = decode_wire_frames(frames, "test-key")
        @test is_ok(decoded)
        @test unwrap(decoded).header_json == msg.header_json

        tampered = decode_wire_frames(frames, "wrong-key")
        @test is_err(tampered)
        @test unwrap_err(tampered).code == :bad_signature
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
end
