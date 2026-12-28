module trim_smoke

function (@main)(args::Vector{String})::Cint
    println(Core.stdout, "trim_smoke ok")
    return Cint(0)
end

end
