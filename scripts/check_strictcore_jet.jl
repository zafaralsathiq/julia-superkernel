using JET
using StrictCore

@strict_struct struct JetPort
    number::Int64
    host::String
    @check number (1 <= number <= 65535)
    @check host !isempty(host)
end

function jet_try_path(flag::Bool)::Union{Ok{Int64,String},Err{Int64,String}}
    r = flag ? Ok{Int64,String}(41) : Err{Int64,String}("err")
    v = @try r
    return Ok{Int64,String}(v + 1)
end

function jet_cap_path()::Int64
    clk = SimClock(Int64(10))
    return advance!(clk, Int64(5))
end

function jet_wire_path()::Bool
    w = SimWire(["ping"])
    r = wire_recv!(w)
    is_ok(r) || return false
    wire_send!(w, "pong")
    return true
end

function check_target(label::String, report)
    reports = JET.get_reports(report)
    if !isempty(reports)
        println(stderr, "JET failed for ", label, ":")
        println(stderr, report)
        return false
    end
    return true
end

ok = true
ok &= check_target("report_opt jet_try_path", JET.report_opt(jet_try_path, (Bool,)))
ok &= check_target("report_call jet_try_path", JET.report_call(jet_try_path, (Bool,)))
ok &= check_target("report_opt jet_cap_path", JET.report_opt(jet_cap_path, ()))
ok &= check_target("report_call jet_cap_path", JET.report_call(jet_cap_path, ()))
ok &= check_target("report_opt jet_wire_path", JET.report_opt(jet_wire_path, ()))
ok &= check_target("report_call jet_wire_path", JET.report_call(jet_wire_path, ()))
ok &= check_target("report_opt JetPort", JET.report_opt(JetPort, (Int64, String)))
ok &= check_target("report_call JetPort", JET.report_call(JetPort, (Int64, String)))

if !ok
    exit(1)
end
println("JET gate passed: 0 dynamic-dispatch or type-error reports")
