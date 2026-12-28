using JWire
using StrictCore
using Test
using JuliaSuperKernel

@testset "JuliaSuperKernel" begin
    @testset "CLI argument parsing" begin
        res = parse_cli_args([
            "--connection-file", "/tmp/kernel-1.json",
            "--lsp-port", "4321",
            "--dap-port", "4322",
            "--project", "/tmp/proj",
        ])
        @test is_ok(res)
        cfg = unwrap(res)
        @test cfg.connection_file == "/tmp/kernel-1.json"
        @test cfg.lsp_port == 4321
        @test cfg.dap_port == 4322
        @test cfg.project_path == "/tmp/proj"

        @test is_err(parse_cli_args(String[]))
    end

    @testset "completeness check" begin
        @test check_code_complete("x = 42") == "complete"
        @test check_code_complete("x = 1\ny = 2") == "complete"
        @test check_code_complete("function f(x)\n  x + 1") == "incomplete"

        ic = check_code_complete_with_indent("function f(x)")
        @test ic.status == "incomplete"
        @test ic.indent == "    "

        inv = check_code_complete_with_indent("x = 1 + )")
        @test inv.status == "invalid"
        @test inv.indent == ""

        # Verify is_complete_reply carries indent over JWire
        replies = WireMessage[]
        cbs = make_callbacks(SuperKernelSession(Module(:ICMod)))
        req = WireMessage(Vector{UInt8}[], """{"msg_id":"ic-1","msg_type":"is_complete_request","session":"s1"}""", "{}", "{}", """{"code":"function f(x)"}""")
        r = dispatch_shell_message!(req, "s1", Ref(0), Dict{String,String}(), cbs, m -> push!(replies, m), _ -> nothing)
        @test is_ok(r)
        @test length(replies) == 1
        @test occursin("\"status\":\"incomplete\"", replies[1].content_json)
        @test occursin("\"indent\":\"    \"", replies[1].content_json)
    end

    @testset "end-to-end console execute + positron.variables comm" begin
        mod = Module(:SuperKernelTestMod)
        session = SuperKernelSession(mod)
        cbs = make_callbacks(session)
        published = WireMessage[]
        replies = WireMessage[]
        comm_targets = Dict{String,String}()
        ecount = Ref(0)

        open_msg = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"open-1","msg_type":"comm_open","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"vars-1","target_name":"positron.variables","data":{}}""",
        )
        r_open = dispatch_shell_message!(open_msg, "s1", ecount, comm_targets, cbs, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(r_open)

        exec_msg = WireMessage(
            [Vector{UInt8}(codeunits("id-1"))],
            """{"msg_id":"exec-1","msg_type":"execute_request","session":"s1"}""",
            "{}",
            "{}",
            """{"code":"x = 42","silent":false}""",
        )
        r_exec = dispatch_shell_message!(exec_msg, "s1", ecount, comm_targets, cbs, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(r_exec)
        @test Core.eval(mod, :x) == 42

        list_msg = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"req-list","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"vars-1","data":{"jsonrpc":"2.0","id":"1","method":"list","params":{}}}""",
        )
        r_list = dispatch_shell_message!(list_msg, "s1", ecount, comm_targets, cbs, m -> push!(replies, m), m -> push!(published, m))
        @test is_ok(r_list)
        @test any(m -> occursin("\"display_name\":\"x\"", m.content_json) && occursin("\"display_value\":\"42\"", m.content_json), published)
    end

    @testset "threadpool isolation (:interactive vs :default)" begin
        st = threadpool_status()
        @test st.default_threads >= 1
        @test st.has_interactive == (st.interactive_threads > 0)

        done_compute = Ref(false)
        t_compute = spawn_compute() do
            sleep(0.3)
            done_compute[] = true
            return :compute_done
        end

        t_heartbeat = spawn_interactive() do
            return :pong
        end
        @test fetch(t_heartbeat) == :pong
        @test fetch(t_compute) == :compute_done
        @test done_compute[] == true
    end

    @testset "live chunked stdout/stderr streaming" begin
        mod = Module(:StreamTestMod)
        session = SuperKernelSession(mod)
        cbs = make_callbacks(session)
        chunks = Tuple{String,String,Float64}[]
        t_start = time()
        res = cbs.on_execute(
            "for i in 1:3; println(i); flush(stdout); sleep(0.08); end; println(stderr, \"oops\"); flush(stderr)",
            true,
            (name, text) -> push!(chunks, (name, text, time() - t_start)),
        )
        @test res.status == "ok"
        out_chunks = filter(c -> c[1] == "stdout", chunks)
        err_chunks = filter(c -> c[1] == "stderr", chunks)
        @test length(out_chunks) >= 2
        @test occursin("1\n", join([c[2] for c in out_chunks]))
        @test occursin("3\n", join([c[2] for c in out_chunks]))
        @test out_chunks[end][3] > out_chunks[1][3]
        @test !isempty(err_chunks) && occursin("oops", join([c[2] for c in err_chunks]))
    end
end
