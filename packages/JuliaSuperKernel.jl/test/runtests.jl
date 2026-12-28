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

    @testset "positron.dataExplorer wiring + safe invokelatest show" begin
        mod = Module(:Phase2Mod)
        Core.eval(mod, :(tbl = (a = [3, 1, 2], b = ["c", "a", "b"])))
        session = SuperKernelSession(mod)
        cbs = make_callbacks(session)
        published = WireMessage[]
        comm_targets = Dict{String,String}()
        ecount = Ref(0)

        open_de = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"de-open","msg_type":"comm_open","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"de-1","target_name":"positron.dataExplorer","data":{"params":{"variable_path":["tbl"],"title":"tbl"}}}""",
        )
        @test is_ok(dispatch_shell_message!(open_de, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test haskey(session.data_explorers, "de-1")

        req_state = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"de-state","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"de-1","data":{"jsonrpc":"2.0","id":"1","method":"get_state","params":{}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_state, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"supported_features\"", m.content_json) && occursin("\"num_rows\":3", m.content_json), published)

        req_vals = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"de-vals","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"de-1","data":{"jsonrpc":"2.0","id":"2","method":"get_data_values","params":{"columns":[{"column_index":0,"spec":{"first_index":0,"last_index":1}}]}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_vals, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"3\",\"1\"", m.content_json), published)

        # Tidier RowFilter JSON + FilterResult response shape
        req_filter = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"de-flt","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"de-1","data":{"jsonrpc":"2.0","id":"3","method":"set_row_filters","params":{"filters":[{"filter_type":"compare","column_schema":{"column_index":0},"params":{"op":">=","value":"2"}}]}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_filter, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"selected_num_rows\":2", m.content_json) && occursin("\"had_errors\":null", m.content_json), published)

        # search_schema, get_schema (column_indices), get_row_labels, export_data_selection
        req_search = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"de-srch","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"de-1","data":{"jsonrpc":"2.0","id":"4","method":"search_schema","params":{"filters":[{"filter_type":"text_search","params":{"term":"b","case_sensitive":false}}],"sort_order":"original"}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_search, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"matches\":[1]", m.content_json), published)

        req_exp = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"de-exp","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"de-1","data":{"jsonrpc":"2.0","id":"5","method":"export_data_selection","params":{"format":"csv"}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_exp, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"format\":\"csv\"", m.content_json) && occursin("3,c", m.content_json), published)

        # Variables "view" opens a kernel-initiated positron.dataExplorer comm and returns comm_id
        open_vars = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"vars-open-de","msg_type":"comm_open","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"vars-de","target_name":"positron.variables","data":{}}""",
        )
        @test is_ok(dispatch_shell_message!(open_vars, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        req_view = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"vars-view","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"vars-de","data":{"jsonrpc":"2.0","id":"6","method":"view","params":{"path":["tbl"]}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_view, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"target_name\":\"positron.dataExplorer\"", m.content_json) && occursin("\"comm_id\":\"de-2\"", m.content_json), published)
        @test any(m -> occursin("\"result\":\"de-2\"", m.content_json), published)

        # Kernel-initiated positron.plot comm + get_intrinsic_size + render (base64 PlotResult)
        cbs.on_execute("struct TestSvgPlot end", false, (_, _) -> nothing)
        cbs.on_execute("Base.show(io::IO, ::MIME\"image/svg+xml\", ::TestSvgPlot) = print(io, \"<svg/>\")", false, (_, _) -> nothing)
        exec_plot = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"exec-plot","msg_type":"execute_request","session":"s1"}""",
            "{}",
            "{}",
            """{"code":"TestSvgPlot()","silent":false}""",
        )
        @test is_ok(dispatch_shell_message!(exec_plot, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test haskey(session.plot_comms, "plot-1")
        @test any(m -> occursin("\"target_name\":\"positron.plot\"", m.content_json) && occursin("\"comm_id\":\"plot-1\"", m.content_json), published)

        req_size = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"plot-sz","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"plot-1","data":{"jsonrpc":"2.0","id":"7","method":"get_intrinsic_size","params":{}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_size, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"id\":\"7\"", m.content_json) && occursin("\"result\":null", m.content_json), published)

        req_render = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"plot-rnd","msg_type":"comm_msg","session":"s1"}""",
            "{}",
            "{}",
            """{"comm_id":"plot-1","data":{"jsonrpc":"2.0","id":"8","method":"render","params":{"format":"svg","pixel_ratio":1.0}}}""",
        )
        @test is_ok(dispatch_shell_message!(req_render, "s1", ecount, comm_targets, cbs, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"mime_type\":\"image/svg+xml\"", m.content_json) && occursin("PHN2Zy8+", m.content_json), published)

        # Hostile Base.show defined in same session uses invokelatest and never crashes
        cbs.on_execute("struct BoomShow end", true, (_, _) -> nothing)
        cbs.on_execute("Base.show(::IO, ::BoomShow) = error(\"boom\")", true, (_, _) -> nothing)
        r_boom = cbs.on_execute("BoomShow()", true, (_, _) -> nothing)
        @test r_boom.status == "ok"
        @test occursin("Error showing value of type", r_boom.result_text)
    end

    @testset "Phase 4 JLiveLSP + JDap integration" begin
        mod = Module(:Phase4Mod)
        Core.eval(mod, :(df_sales = (amount = [10, 20], region = ["east", "west"])))
        session = SuperKernelSession(mod)

        items = live_completions(session, "df_sales.am")
        @test [i.label for i in items] == ["amount"]
        @test items[1].kind == "column"

        diags = live_diagnostics("function bad()::Result\n  return Ok(1)\nend")
        @test any(d -> d.code == "untyped_result" && d.severity == "error", diags)

        bps = JuliaSuperKernel.JDap.set_breakpoints!(session.dap, "/tmp/app.jl", Int64[12, 30])
        @test is_ok(bps)
        @test length(JuliaSuperKernel.JDap.list_breakpoints(session.dap, "/tmp/app.jl")) == 2
        @test JuliaSuperKernel.JDap.clear_breakpoints!(session.dap, "/tmp/app.jl") == 2
    end

    @testset "Phase 5 crash recovery and malformed comm resilience" begin
        mod = Module(:RecoveryMod)
        s1 = SuperKernelSession(mod)
        cbs1 = make_callbacks(s1)
        published = WireMessage[]
        comm_targets = Dict{String,String}()
        ecount = Ref(0)

        # User error in execute leaves session healthy for subsequent calls
        err_res = cbs1.on_execute("error(\"simulated crash\")", false, (_, _) -> nothing)
        @test err_res.status == "error"
        @test occursin("simulated crash", err_res.error_value)
        ok_res = cbs1.on_execute("survivor = 77", false, (_, _) -> nothing)
        @test ok_res.status == "ok"

        # Fresh session reconstructs state from surviving module cleanly
        s2 = SuperKernelSession(mod)
        cbs2 = make_callbacks(s2)
        open_vars = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"rec-open","msg_type":"comm_open","session":"s2"}""",
            "{}",
            "{}",
            """{"comm_id":"vars-rec","target_name":"positron.variables","data":{}}""",
        )
        @test is_ok(dispatch_shell_message!(open_vars, "s2", ecount, comm_targets, cbs2, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("\"display_name\":\"survivor\"", m.content_json) && occursin("\"display_value\":\"77\"", m.content_json), published)
        @test [i.label for i in live_completions(s2, "surv")] == ["survivor"]
        @test isempty(s2.data_explorers)
        @test isempty(s2.plot_comms)

        # Malformed JSON-RPC payload returns -32602 error without crashing
        bad_rpc = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"rec-bad","msg_type":"comm_msg","session":"s2"}""",
            "{}",
            "{}",
            """{"comm_id":"vars-rec","data":"{not-json"}""",
        )
        @test is_ok(dispatch_shell_message!(bad_rpc, "s2", ecount, comm_targets, cbs2, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("-32602", m.content_json) && occursin("Invalid JSON-RPC payload", m.content_json), published)

        # CommRegistry rejects unknown target with comm_close
        unknown_open = WireMessage(
            Vector{UInt8}[],
            """{"msg_id":"rec-unk","msg_type":"comm_open","session":"s2"}""",
            "{}",
            "{}",
            """{"comm_id":"unk-1","target_name":"positron.unknown","data":{}}""",
        )
        @test is_ok(dispatch_shell_message!(unknown_open, "s2", ecount, comm_targets, cbs2, _ -> nothing, m -> push!(published, m)))
        @test any(m -> occursin("comm_close", m.header_json) && occursin("unk-1", m.content_json), published)
        @test haskey(s2.comms.handlers, "positron.variables")
        @test haskey(s2.comms.handlers, "positron.dataExplorer")
        @test haskey(s2.comms.handlers, "positron.plot")
    end
end
