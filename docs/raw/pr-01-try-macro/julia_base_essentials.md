# [Essentials](https://docs.julialang.org/en/v1/base/base/#Essentials)

## [Introduction](https://docs.julialang.org/en/v1/base/base/#Introduction)

Julia Base contains a range of functions and macros appropriate for performing scientific and numerical computing, but is also as broad as those of many general-purpose programming languages. Additional functionality is available from a growing collection of [available packages](https://julialang.org/packages/). Functions are grouped by topic below.

Some general notes:

- To use module functions, use `import Module` to import the module, and `Module.fn(x)` to use the functions.
- Alternatively, `using Module` will import all exported `Module` functions into the current namespace.
- By convention, function names ending with an exclamation point (`!`) modify their arguments. Some functions have both modifying (e.g., `sort!`) and non-modifying (`sort`) versions.

The behaviors of `Base` and standard libraries are stable as defined in [SemVer](https://semver.org/) only if they are documented; i.e., included in the [Julia documentation](https://docs.julialang.org/) and not marked as unstable. See [API FAQ](https://docs.julialang.org/en/v1/manual/faq/#man-api) for more information.

## [Getting Around](https://docs.julialang.org/en/v1/base/base/#Getting-Around)

**[`Base.exit`](https://docs.julialang.org/en/v1/base/base/#Base.exit) — Function**

```julia
exit(code=0)
```

Stop the program with an exit code. The default exit code is zero, indicating that the program completed successfully. In an interactive session, `exit()` can be called with the keyboard shortcut `^D`.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/initdefs.jl#L21-L27)

**[`Base.atexit`](https://docs.julialang.org/en/v1/base/base/#Base.atexit) — Function**

```julia
atexit(f)
```

Register a zero- or one-argument function `f()` to be called at process exit. `atexit()` hooks are called in last in first out (LIFO) order and run before object finalizers.

If `f` has a method defined for one integer argument, it will be called as `f(n::Int32)`, where `n` is the current exit code, otherwise it will be called as `f()`.

The one-argument form requires Julia 1.9

Exit hooks are allowed to call `exit(n)`, in which case Julia will exit with exit code `n` (instead of the original exit code). If more than one exit hook calls `exit(n)`, then Julia will exit with the exit code corresponding to the last called exit hook that calls `exit(n)`. (Because exit hooks are called in LIFO order, "last called" is equivalent to "first registered".)

Note: Once all exit hooks have been called, no more exit hooks can be registered, and any call to `atexit(f)` after all hooks have completed will throw an exception. This situation may occur if you are registering exit hooks from background Tasks that may still be executing concurrently during shutdown.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/initdefs.jl#L426-L450)

**[`Base.isinteractive`](https://docs.julialang.org/en/v1/base/base/#Base.isinteractive) — Function**

```julia
isinteractive()::Bool
```

Determine whether Julia is running an interactive session.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/initdefs.jl#L35-L39)

**[`Base.summarysize`](https://docs.julialang.org/en/v1/base/base/#Base.summarysize) — Function**

```julia
Base.summarysize(obj; count = false, exclude=Union{...}, chargeall=Union{...})::Int
```

Compute all unique objects reachable from the argument and return either their size in memory (in bytes) or the number of allocations they span.

**Keyword Arguments**

- `count`: if false, return the total size of the objects in memory. if true, return the number of allocations spanned by the object.
- `exclude`: specifies the types of objects to exclude from the traversal.
- `chargeall`: specifies the types of objects to always charge the size of all of their fields, even if those fields would normally be excluded.

See also [`sizeof`](https://docs.julialang.org/en/v1/base/base/#Base.sizeof-Tuple{Type}).

**Examples**

```julia-repl
julia> Base.summarysize(1.0)
8

julia> Base.summarysize(Ref(rand(100)))
848

julia> sizeof(Ref(rand(100)))
8

julia> Base.summarysize(Core.svec(1.0, "testing", true); count=true)
4
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/summarysize.jl#L15-L44)

**[`Base.__precompile__`](https://docs.julialang.org/en/v1/base/base/#Base.__precompile__) — Function**

```julia
__precompile__(isprecompilable::Bool)
```

Specify whether the file calling this function is precompilable, defaulting to `true`. If a module or file is *not* safely precompilable, it should call `__precompile__(false)` in order to throw an error if Julia attempts to precompile it.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L2441-L2447)

**[`Base.include`](https://docs.julialang.org/en/v1/base/base/#Base.include) — Function**

```julia
Base.include([mapexpr::Function,] m::Module, path::AbstractString)
```

Evaluate the contents of the input source file in the global scope of module `m`. Every module (except those defined with [`baremodule`](https://docs.julialang.org/en/v1/base/base/#baremodule)) has its own definition of `include` omitting the `m` argument, which evaluates the file in that module. Returns the result of the last evaluated expression of the input file. During including, a task-local include path is set to the directory containing the file. Nested calls to `include` will search relative to that path. This function is typically used to load source interactively, or to combine files in packages that are broken into multiple source files.

The optional first argument `mapexpr` can be used to transform the included code before it is evaluated: for each parsed expression `expr` in `path`, the `include` function actually evaluates `mapexpr(expr)`. If it is omitted, `mapexpr` defaults to [`identity`](https://docs.julialang.org/en/v1/base/base/#Base.identity).

Julia 1.5 is required for passing the `mapexpr` argument.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L3120-L3137)

**[`include`](https://docs.julialang.org/en/v1/base/base/#include) — Function**

```julia
include([mapexpr::Function,] path::AbstractString)
```

Evaluate the contents of the input source file in the global scope of the containing module. Every `Module` (except those defined with `baremodule`) has a private 1-argument definition of `include`, which evaluates the file in that module, for use inside that module. Returns the result of the last evaluated expression of the input file. During including, a task-local include path is set to the directory containing the file. Nested calls to `include` will search relative to that path. This function is typically used to load source interactively, or to combine files in packages that are broken into multiple source files. The argument `path` is normalized using [`normpath`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.normpath) which will resolve relative path tokens such as `..` and convert `/` to the appropriate path separator.

The optional first argument `mapexpr` can be used to transform the included code before it is evaluated: for each parsed expression `expr` in `path`, the `include` function actually evaluates `mapexpr(expr)`. If it is omitted, `mapexpr` defaults to [`identity`](https://docs.julialang.org/en/v1/base/base/#Base.identity).

Use [`Base.include`](https://docs.julialang.org/en/v1/base/base/#Base.include) to evaluate a file into another module.

Julia's syntax lowering recognizes an explicit call to a literal `include` at top-level and inserts an implicit `@Core.latestworld` to make any include'd definitions visible to subsequent code. Note however that this recognition is *syntactic*. I.e. assigning `const myinclude = include` may require an explicit `@Core.latestworld` call after `myinclude`.

Julia 1.5 is required for passing the `mapexpr` argument.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysimg.jl#L14-L42)

**[`Base.include_string`](https://docs.julialang.org/en/v1/base/base/#Base.include_string) — Function**

```julia
include_string([mapexpr::Function,] m::Module, code::AbstractString, filename::AbstractString="string")
```

Like [`include`](https://docs.julialang.org/en/v1/base/base/#Base.include), except reads code from the given string rather than from a file.

The optional first argument `mapexpr` can be used to transform the included code before it is evaluated: for each parsed expression `expr` in `code`, the `include_string` function actually evaluates `mapexpr(expr)`. If it is omitted, `mapexpr` defaults to [`identity`](https://docs.julialang.org/en/v1/base/base/#Base.identity).

Julia 1.5 is required for passing the `mapexpr` argument.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L3035-L3046)

**[`Base.include_dependency`](https://docs.julialang.org/en/v1/base/base/#Base.include_dependency) — Function**

```julia
include_dependency(path::AbstractString; track_content::Bool=true)
```

In a module, declare that the file, directory, or symbolic link specified by `path` (relative or absolute) is a dependency for precompilation; that is, if `track_content=true` the module will need to be recompiled if the content of `path` changes (if `path` is a directory the content equals `join(readdir(path))`). If `track_content=false` recompilation is triggered when the modification time `mtime` of `path` changes.

This is only needed if your module depends on a path that is not used via [`include`](https://docs.julialang.org/en/v1/base/base/#Base.include). It has no effect outside of compilation.

Keyword argument `track_content` requires at least Julia 1.11. An error is now thrown if `path` is not readable.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L2410-L2425)

**[`__init__`](https://docs.julialang.org/en/v1/base/base/#__init__) — Keyword**

```julia
__init__
```

The `__init__()` function in a module executes immediately *after* the module is loaded at runtime for the first time. It is called once, after all other statements in the module have been executed. Because it is called after fully importing the module, `__init__` functions of submodules will be executed first. Two typical uses of `__init__` are calling runtime initialization functions of external C libraries and initializing global constants that involve pointers returned by external libraries. See the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for more details.

See also: [`OncePerProcess`](https://docs.julialang.org/en/v1/base/base/#Base.OncePerProcess).

**Examples**

```julia
const foo_data_ptr = Ref{Ptr{Cvoid}}(0)
function __init__()
    ccall((:foo_init, :libfoo), Cvoid, ())
    foo_data_ptr[] = ccall((:foo_data, :libfoo), Ptr{Cvoid}, ())
    nothing
end
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L153-L175)

**[`Base.OncePerProcess`](https://docs.julialang.org/en/v1/base/base/#Base.OncePerProcess) — Type**

```julia
OncePerProcess{T}(init::Function)() -> T
```

Calling a `OncePerProcess` object returns a value of type `T` by running the function `initializer` exactly once per process. All concurrent and future calls in the same process will return exactly the same value. This is useful in code that will be precompiled, as it allows setting up caches or other state which won't get serialized.

This type requires Julia 1.12 or later.

**Example**

```julia-repl
julia> const global_state = Base.OncePerProcess{Vector{UInt32}}() do
           println("Making lazy global value...done.")
           return [Libc.rand()]
       end;

julia> (procstate = global_state()) |> typeof
Making lazy global value...done.
Vector{UInt32} (alias for Array{UInt32, 1})

julia> procstate === global_state()
true

julia> procstate === fetch(@async global_state())
true
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/lock.jl#L698-L728)

**[`Base.OncePerTask`](https://docs.julialang.org/en/v1/base/base/#Base.OncePerTask) — Type**

```julia
OncePerTask{T}(init::Function)() -> T
```

Calling a `OncePerTask` object returns a value of type `T` by running the function `initializer` exactly once per Task. All future calls in the same Task will return exactly the same value.

See also: [`task_local_storage`](https://docs.julialang.org/en/v1/base/parallel/#Base.task_local_storage-Tuple{Any}).

This type requires Julia 1.12 or later.

**Example**

```julia-repl
julia> const task_state = Base.OncePerTask{Vector{UInt32}}() do
           println("Making lazy task value...done.")
           return [Libc.rand()]
       end;

julia> (taskvec = task_state()) |> typeof
Making lazy task value...done.
Vector{UInt32} (alias for Array{UInt32, 1})

julia> taskvec === task_state()
true

julia> taskvec === fetch(@async task_state())
Making lazy task value...done.
false
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/lock.jl#L949-L979)

**[`Base.OncePerThread`](https://docs.julialang.org/en/v1/base/base/#Base.OncePerThread) — Type**

```julia
OncePerThread{T}(init::Function)() -> T
```

Calling a `OncePerThread` object returns a value of type `T` by running the function `initializer` exactly once per thread. All future calls in the same thread, and concurrent or future calls with the same thread id, will return exactly the same value. The object can also be indexed by the threadid for any existing thread, to get (or initialize *on this thread*) the value stored for that thread. Incorrect usage can lead to data-races or memory corruption so use only if that behavior is correct within your library's threading-safety design.

It is not necessarily true that a Task only runs on one thread, therefore the value returned here may alias other values or change in the middle of your program. This function may get deprecated in the future. If initializer yields, the thread running the current task after the call might not be the same as the one at the start of the call.

See also: [`OncePerTask`](https://docs.julialang.org/en/v1/base/base/#Base.OncePerTask).

This type requires Julia 1.12 or later.

**Example**

```julia-repl
julia> const thread_state = Base.OncePerThread{Vector{UInt32}}() do
           println("Making lazy thread value...done.")
           return [Libc.rand()]
       end;

julia> (threadvec = thread_state()) |> typeof
Making lazy thread value...done.
Vector{UInt32} (alias for Array{UInt32, 1})

julia> threadvec === fetch(@async thread_state())
true

julia> threadvec === thread_state[Threads.threadid()]
true
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/lock.jl#L801-L841)

**[`Base.which`](https://docs.julialang.org/en/v1/base/base/#Base.which-Tuple{Any,%20Any}) — Method**

```julia
which(f, types)
```

Returns the method of `f` (a `Method` object) that would be called for arguments of the given `types`.

If `types` is an abstract type, then the method that would be called by `invoke` is returned.

See also: [`parentmodule`](https://docs.julialang.org/en/v1/base/base/#Base.parentmodule), [`@which`](https://docs.julialang.org/en/v1/stdlib/InteractiveUtils/#InteractiveUtils.@which), and [`@edit`](https://docs.julialang.org/en/v1/stdlib/InteractiveUtils/#InteractiveUtils.@edit).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L948-L956)

**[`Base.methods`](https://docs.julialang.org/en/v1/base/base/#Base.methods) — Function**

```julia
methods(f, [types], [module])
```

Return the method table for `f`.

If `types` is specified, return an array of methods whose types match. If `module` is specified, return an array of methods defined in that module. A list of modules can also be specified as an array or set.

At least Julia 1.4 is required for specifying a module.

See also: [`which`](https://docs.julialang.org/en/v1/base/base/#Base.which-Tuple{Any,%20Any}), [`@which`](https://docs.julialang.org/en/v1/stdlib/InteractiveUtils/#InteractiveUtils.@which) and [`methodswith`](https://docs.julialang.org/en/v1/stdlib/InteractiveUtils/#InteractiveUtils.methodswith).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1542-L1555)

**[`Base.@show`](https://docs.julialang.org/en/v1/base/base/#Base.@show) — Macro**

```julia
@show exs...
```

Prints one or more expressions, and their results, to `stdout`, and returns the last result.

See also: [`show`](https://docs.julialang.org/en/v1/base/io-network/#Base.show-Tuple{IO,%20Any}), [`@info`](https://docs.julialang.org/en/v1/stdlib/Logging/#man-logging), [`println`](https://docs.julialang.org/en/v1/base/io-network/#Base.println).

**Examples**

```julia-repl
julia> x = @show 1+2
1 + 2 = 3
3

julia> @show x^2 x/2;
x ^ 2 = 9
x / 2 = 1.5
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/show.jl#L1260-L1277)

**[`Base.MainInclude.ans`](https://docs.julialang.org/en/v1/base/base/#Base.MainInclude.ans) — Constant**

```julia
ans
```

A variable referring to the last computed value, automatically imported to the interactive prompt.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/client.jl#L540-L544)

**[`Base.MainInclude.err`](https://docs.julialang.org/en/v1/base/base/#Base.MainInclude.err) — Constant**

```julia
err
```

A variable referring to the last thrown errors, automatically imported to the interactive prompt. The thrown errors are collected in a stack of exceptions.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/client.jl#L547-L552)

**[`Base.active_project`](https://docs.julialang.org/en/v1/base/base/#Base.active_project) — Function**

```julia
active_project()
```

Return the path of the active `Project.toml` file. See also [`Base.set_active_project`](https://docs.julialang.org/en/v1/base/base/#Base.set_active_project).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/initdefs.jl#L326-L330)

**[`Base.set_active_project`](https://docs.julialang.org/en/v1/base/base/#Base.set_active_project) — Function**

```julia
set_active_project(projfile::Union{AbstractString,Nothing})
```

Set the active `Project.toml` file to `projfile`. See also [`Base.active_project`](https://docs.julialang.org/en/v1/base/base/#Base.active_project).

This function requires at least Julia 1.8.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/initdefs.jl#L355-L362)

**[`Base.active_manifest`](https://docs.julialang.org/en/v1/base/base/#Base.active_manifest) — Function**

```julia
active_manifest()
active_manifest(project_file::AbstractString)
```

Return the path of the active manifest file, or the manifest file that would be used for a given `project_file`.

In a stacked environment (where multiple environments exist in the load path), this returns the manifest file for the primary (active) environment only, not the manifests from other environments in the stack. See the manual section on [Environment stacks](https://docs.julialang.org/en/v1/manual/code-loading/#Environment-stacks) for more details on how stacked environments work.

See [`Project environments`](https://docs.julialang.org/en/v1/manual/code-loading/#project-environments) for details on the difference between a project and a manifest, and the naming options and their priority in package loading.

See also [`Base.active_project`](https://docs.julialang.org/en/v1/base/base/#Base.active_project), [`Base.set_active_project`](https://docs.julialang.org/en/v1/base/base/#Base.set_active_project).

This function requires at least Julia 1.13.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/initdefs.jl#L374-L391)

## [Keywords](https://docs.julialang.org/en/v1/base/base/#Keywords)

This is the list of reserved keywords in Julia: `baremodule`, `begin`, `break`, `catch`, `const`, `continue`, `do`, `else`, `elseif`, `end`, `export`, `false`, `finally`, `for`, `function`, `global`, `if`, `import`, `let`, `local`, `macro`, `module`, `quote`, `return`, `struct`, `true`, `try`, `using`, `while`. Those keywords are not allowed to be used as variable names.

The following two-word sequences are reserved: `abstract type`, `mutable struct`, `primitive type`. However, you can create variables with names: `abstract`, `mutable`, `primitive` and `type`.

Finally: `where` is parsed as an infix operator for writing parametric method and type definitions; `in` and `isa` are parsed as infix operators; `public` is parsed as a keyword when beginning a toplevel statement; `outer` is parsed as a keyword when used to modify the scope of a variable in an iteration specification of a `for` loop; and `as` is used as a keyword to rename an identifier brought into scope by `import` or `using`. Creation of variables named `where`, `in`, `isa`, `outer` and `as` is allowed, though.

**[`module`](https://docs.julialang.org/en/v1/base/base/#module) — Keyword**

```julia
module
```

`module` declares a [`Module`](https://docs.julialang.org/en/v1/base/base/#Core.Module), which is a separate global variable workspace. Within a module, you can control which names from other modules are visible (via importing), and specify which of your names are intended to be public (via `export` and `public`). Modules allow you to create top-level definitions without worrying about name conflicts when your code is used together with somebody else’s. See the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for more details.

**Examples**

```julia
module Foo
import Base.show
export MyType, foo

struct MyType
    x
end

bar(x) = 2x
foo(a::MyType) = bar(a.x) + 1
show(io::IO, a::MyType) = print(io, "MyType $(a.x)")
end
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L125-L150)

**[`export`](https://docs.julialang.org/en/v1/base/base/#export) — Keyword**

```julia
export
```

`export` is used within modules to tell Julia which names should be made available to the user. For example: `export foo` makes the name `foo` available when [`using`](https://docs.julialang.org/en/v1/base/base/#using) the module. See the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for details.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L61-L68)

**[`public`](https://docs.julialang.org/en/v1/base/base/#public) — Keyword**

```julia
public
```

`public` is used within modules to tell Julia which names are part of the public API of the module. For example: `public foo` indicates that the name `foo` is public, without making it available when [`using`](https://docs.julialang.org/en/v1/base/base/#using) the module.

As [`export`](https://docs.julialang.org/en/v1/base/base/#export) already indicates that a name is public, it is unnecessary and an error to declare a name both as `public` and as `export`ed. See the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for details.

The public keyword was added in Julia 1.11. Prior to this the notion of publicness was less explicit.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L71-L85)

**[`import`](https://docs.julialang.org/en/v1/base/base/#import) — Keyword**

```julia
import
```

`import Foo` will load the module or package `Foo`. Names from the imported `Foo` module can be accessed with dot syntax (e.g. `Foo.foo` to access the name `foo`). See the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for details.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L51-L58)

**[`using`](https://docs.julialang.org/en/v1/base/base/#using) — Keyword**

```julia
using
```

`using Foo` will load the module or package `Foo` and make its [`export`](https://docs.julialang.org/en/v1/base/base/#export)ed names available for direct use. Names can also be used via dot syntax (e.g. `Foo.foo` to access the name `foo`), whether they are `export`ed or not. See the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for details.

When two or more packages/modules export a name and that name does not refer to the same thing in each of the packages, and the packages are loaded via `using` without an explicit list of names, it is an error to reference that name without qualification. It is thus recommended that code intended to be forward-compatible with future versions of its dependencies and of Julia, e.g., code in released packages, list the names it uses from each loaded package, e.g., `using Foo: Foo, f` rather than `using Foo`.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L33-L48)

**[`as`](https://docs.julialang.org/en/v1/base/base/#as) — Keyword**

```julia
as
```

`as` is used as a keyword to rename an identifier brought into scope by `import` or `using`, for the purpose of working around name conflicts as well as for shortening names. (Outside of `import` or `using` statements, `as` is not a keyword and can be used as an ordinary identifier.)

`import LinearAlgebra as LA` brings the imported `LinearAlgebra` standard library into scope as `LA`.

`import LinearAlgebra: eigen as eig, cholesky as chol` brings the `eigen` and `cholesky` methods from `LinearAlgebra` into scope as `eig` and `chol` respectively.

`as` works with `using` only when individual identifiers are brought into scope. For example, `using LinearAlgebra: eigen as eig` or `using LinearAlgebra: eigen as eig, cholesky as chol` works, but `using LinearAlgebra as LA` is invalid syntax, since it is nonsensical to rename *all* exported names from `LinearAlgebra` to `LA`.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L88-L106)

**[`baremodule`](https://docs.julialang.org/en/v1/base/base/#baremodule) — Keyword**

```julia
baremodule
```

`baremodule` declares a module that does not contain `using Base` or local definitions of [`eval`](https://docs.julialang.org/en/v1/base/base/#eval) and [`include`](https://docs.julialang.org/en/v1/base/base/#Base.include). It does still import `Core`. In other words,

```julia
module Mod

...

end
```

is equivalent to

```julia
baremodule Mod

using Base

eval(x) = Core.eval(Mod, x)
include(p) = Base.include(Mod, p)

...

end
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L178-L206)

**[`function`](https://docs.julialang.org/en/v1/base/base/#function) — Keyword**

```julia
function
```

Functions are defined with the `function` keyword:

```julia
function add(a, b)
    return a + b
end
```

Or the short form notation:

```julia
add(a, b) = a + b
```

The use of the [`return`](https://docs.julialang.org/en/v1/base/base/#return) keyword is exactly the same as in other languages, but is often optional. A function without an explicit `return` statement will return the last expression in the function body.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L815-L834)

**[`macro`](https://docs.julialang.org/en/v1/base/base/#macro) — Keyword**

```julia
macro
```

`macro` defines a method for inserting generated code into a program. A macro maps a sequence of argument expressions to a returned expression, and the resulting expression is substituted directly into the program at the point where the macro is invoked. Macros are a way to run generated code without calling [`eval`](https://docs.julialang.org/en/v1/base/base/#eval), since the generated code instead simply becomes part of the surrounding program. Macro arguments may include expressions, literal values, and symbols. Macros can be defined for variable number of arguments (varargs), but do not accept keyword arguments. Every macro also implicitly gets passed the arguments `__source__`, which contains the line number and file name the macro is called from, and `__module__`, which is the module the macro is expanded in.

See the manual section on [Metaprogramming](https://docs.julialang.org/en/v1/manual/metaprogramming/#Metaprogramming) for more information about how to write a macro.

**Examples**

```julia-repl
julia> macro sayhello(name)
           return :( println("Hello, ", $name, "!") )
       end
@sayhello (macro with 1 method)

julia> @sayhello "Charlie"
Hello, Charlie!

julia> macro saylots(x...)
           return :( println("Say: ", $(x...)) )
       end
@saylots (macro with 1 method)

julia> @saylots "hey " "there " "friend"
Say: hey there friend
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L227-L262)

**[`return`](https://docs.julialang.org/en/v1/base/base/#return) — Keyword**

```julia
return
```

`return x` causes the enclosing function to exit early, passing the given value `x` back to its caller. `return` by itself with no value is equivalent to `return nothing` (see [`nothing`](https://docs.julialang.org/en/v1/base/constants/#Core.nothing)).

```julia
function compare(a, b)
    a == b && return "equal to"
    a < b ? "less than" : "greater than"
end
```

In general you can place a `return` statement anywhere within a function body, including within deeply nested loops or conditionals, but be careful with `do` blocks. For example:

```julia
function test1(xs)
    for x in xs
        iseven(x) && return 2x
    end
end

function test2(xs)
    map(xs) do x
        iseven(x) && return 2x
        x
    end
end
```

In the first example, the return breaks out of `test1` as soon as it hits an even number, so `test1([5,6,7])` returns `12`.

You might expect the second example to behave the same way, but in fact the `return` there only breaks out of the *inner* function (inside the `do` block) and gives a value back to `map`. `test2([5,6,7])` then returns `[5,12,7]`.

When used in a top-level expression (i.e. outside any function), `return` causes the entire current top-level expression to terminate early.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L863-L903)

**[`do`](https://docs.julialang.org/en/v1/base/base/#do) — Keyword**

```julia
do
```

Create an anonymous function and pass it as the first argument to a function call. For example:

```julia
map(1:10) do x
    2x
end
```

is equivalent to `map(x->2x, 1:10)`.

Use multiple arguments like so:

```julia
map(1:10, 11:20) do x, y
    x + y
end
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1215-L1237)

**[`begin`](https://docs.julialang.org/en/v1/base/base/#begin) — Keyword**

```julia
begin
```

`begin...end` denotes a block of code.

```julia
begin
    println("Hello, ")
    println("World!")
end
```

Usually `begin` will not be necessary, since keywords such as [`function`](https://docs.julialang.org/en/v1/base/base/#function) and [`let`](https://docs.julialang.org/en/v1/base/base/#let) implicitly begin blocks of code. See also [`;`](https://docs.julialang.org/en/v1/base/base/#;).

`begin` may also be used when indexing to represent the first index of a collection or the first index of a dimension of an array. For example, `a[begin]` is the first element of an array `a`.

Use of `begin` as an index requires Julia 1.4 or later.

**Examples**

```julia-repl
julia> A = [1 2; 3 4]
2×2 Matrix{Int64}:
 1  2
 3  4

julia> A[begin, :]
2-element Matrix{Int64}:
 1
 2
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1454-L1488)

**[`end`](https://docs.julialang.org/en/v1/base/base/#end) — Keyword**

```julia
end
```

`end` marks the conclusion of a block of expressions, for example [`module`](https://docs.julialang.org/en/v1/base/base/#module), [`struct`](https://docs.julialang.org/en/v1/base/base/#struct), [`mutable struct`](https://docs.julialang.org/en/v1/base/base/#mutable%20struct), [`begin`](https://docs.julialang.org/en/v1/base/base/#begin), [`let`](https://docs.julialang.org/en/v1/base/base/#let), [`for`](https://docs.julialang.org/en/v1/base/base/#for) etc.

`end` may also be used when indexing to represent the last index of a collection or the last index of a dimension of an array.

**Examples**

```julia-repl
julia> A = [1 2; 3 4]
2×2 Matrix{Int64}:
 1  2
 3  4

julia> A[end, :]
2-element Vector{Int64}:
 3
 4
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1008-L1030)

**[`let`](https://docs.julialang.org/en/v1/base/base/#let) — Keyword**

```julia
let
```

`let` blocks create a new hard scope and optionally introduce new local bindings.

Just like the [other scope constructs](https://docs.julialang.org/en/v1/manual/variables-and-scoping/#man-scope-table), `let` blocks define the block of code where newly introduced local variables are accessible. Additionally, the syntax has a special meaning for comma-separated assignments and variable names that may optionally appear on the same line as the `let`:

```julia
let var1 = value1, var2, var3 = value3
    code
end
```

The variables introduced on this line are local to the `let` block and the assignments are evaluated in order, with each right-hand side evaluated in the scope without considering the name on the left-hand side. Therefore it makes sense to write something like `let x = x`, since the two `x` variables are distinct with the left-hand side locally shadowing the `x` from the outer scope. This can even be a useful idiom as new local variables are freshly created each time local scopes are entered, but this is only observable in the case of variables that outlive their scope via closures. A `let` variable without an assignment, such as `var2` in the example above, declares a new local variable that is not yet bound to a value.

By contrast, [`begin`](https://docs.julialang.org/en/v1/base/base/#begin) blocks also group multiple expressions together but do not introduce scope or have the special assignment syntax.

**Examples**

In the function below, there is a single `x` that is iteratively updated three times by the `map`. The closures returned all reference that one `x` at its final value:

```julia-repl
julia> function test_outer_x()
           x = 0
           map(1:3) do _
               x += 1
               return ()->x
           end
       end
test_outer_x (generic function with 1 method)

julia> [f() for f in test_outer_x()]
3-element Vector{Int64}:
 3
 3
 3
```

If, however, we add a `let` block that introduces a *new* local variable we will end up with three distinct variables being captured (one at each iteration) even though we chose to use (shadow) the same name.

```julia-repl
julia> function test_let_x()
           x = 0
           map(1:3) do _
               x += 1
               let x = x
                   return ()->x
               end
           end
       end
test_let_x (generic function with 1 method)

julia> [f() for f in test_let_x()]
3-element Vector{Int64}:
 1
 2
 3
```

All scope constructs that introduce new local variables behave this way when repeatedly run; the distinctive feature of `let` is its ability to succinctly declare new `local`s that may shadow outer variables of the same name. For example, directly using the argument of the `do` function similarly captures three distinct variables:

```julia-repl
julia> function test_do_x()
           map(1:3) do x
               return ()->x
           end
       end
test_do_x (generic function with 1 method)

julia> [f() for f in test_do_x()]
3-element Vector{Int64}:
 1
 2
 3
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L528-L624)

**[`if`](https://docs.julialang.org/en/v1/base/base/#if) — Keyword**

```julia
if/elseif/else
```

`if`/`elseif`/`else` performs conditional evaluation, which allows portions of code to be evaluated or not evaluated depending on the value of a boolean expression. Here is the anatomy of the `if`/`elseif`/`else` conditional syntax:

```julia
if x < y
    println("x is less than y")
elseif x > y
    println("x is greater than y")
else
    println("x is equal to y")
end
```

If the condition expression `x < y` is true, then the corresponding block is evaluated; otherwise the condition expression `x > y` is evaluated, and if it is true, the corresponding block is evaluated; if neither expression is true, the `else` block is evaluated. The `elseif` and `else` blocks are optional, and as many `elseif` blocks as desired can be used.

In contrast to some other languages conditions must be of type `Bool`. It does not suffice for conditions to be convertible to `Bool`.

```julia-repl
julia> if 1 end
ERROR: TypeError: non-boolean (Int64) used in boolean context
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L906-L934)

**[`for`](https://docs.julialang.org/en/v1/base/base/#for) — Keyword**

```julia
for
```

`for` loops repeatedly evaluate a block of statements while iterating over a sequence of values.

The iteration variable is always a new variable, even if a variable of the same name exists in the enclosing scope. Use [`outer`](https://docs.julialang.org/en/v1/base/base/#outer) to reuse an existing local variable for iteration.

**Examples**

```julia-repl
julia> for i in [1, 4, 0]
           println(i)
       end
1
4
0
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L962-L981)

**[`while`](https://docs.julialang.org/en/v1/base/base/#while) — Keyword**

```julia
while
```

`while` loops repeatedly evaluate a conditional expression, and continue evaluating the body of the while loop as long as the expression remains true. If the condition expression is false when the while loop is first reached, the body is never evaluated.

**Examples**

```julia-repl
julia> i = 1
1

julia> while i < 5
           println(i)
           global i += 1
       end
1
2
3
4
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L984-L1005)

**[`break`](https://docs.julialang.org/en/v1/base/base/#break) — Keyword**

```julia
break
```

Break out of a loop immediately.

**Examples**

```julia-repl
julia> i = 0
0

julia> while true
           global i += 1
           i > 5 && break
           println(i)
       end
1
2
3
4
5
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1173-L1194)

**[`continue`](https://docs.julialang.org/en/v1/base/base/#continue) — Keyword**

```julia
continue
```

Skip the rest of the current loop iteration.

**Examples**

```julia-repl
julia> for i = 1:6
           iseven(i) && continue
           println(i)
       end
1
3
5
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1197-L1212)

**[`try`](https://docs.julialang.org/en/v1/base/base/#try) — Keyword**

```julia
try/catch
```

A `try`/`catch` statement allows intercepting errors (exceptions) thrown by [`throw`](https://docs.julialang.org/en/v1/base/base/#Core.throw) so that program execution can continue. For example, the following code attempts to write a file, but warns the user and proceeds instead of terminating execution if the file cannot be written:

```julia
try
    open("/danger", "w") do f
        println(f, "Hello")
    end
catch
    @warn "Could not write file."
end
```

or, when the file cannot be read into a variable:

```julia
lines = try
    open("/danger", "r") do f
        readlines(f)
    end
catch
    @warn "File not found."
end
```

The syntax `catch e` (where `e` is any variable) assigns the thrown exception object to the given variable within the `catch` block.

```julia
try
    a_dangerous_operation()
catch e
    if isa(e, EOFError)
        @warn "The operation failed - EOF."
    elseif isa(e, OutOfMemoryError)
        @warn "The operation failed - OOM."
    else
        rethrow() # ensure other exceptions can bubble up the call stack
    end
end
```

The power of the `try`/`catch` construct lies in the ability to unwind a deeply nested computation immediately to a much higher level in the stack of calling functions.

A `try/catch` block can also have an `else` clause that executes only if no exception occurred:

```julia
try
    a_dangerous_operation()
catch
    @warn "The operation failed."
else
    @info "The operation succeeded."
end
```

A `try` or `try`/`catch` block can also have a [`finally`](https://docs.julialang.org/en/v1/base/base/#finally) clause that executes at the end, regardless of whether an exception occurred. For example, this can be used to guarantee that an opened file is closed:

```julia
f = open("file")
try
    operate_on_file(f)
catch
    @warn "An error occurred!"
finally
    close(f)
end
```

(`finally` can also be used without a `catch` block.)

Else clauses require at least Julia 1.8.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1033-L1111)

**[`finally`](https://docs.julialang.org/en/v1/base/base/#finally) — Keyword**

```julia
finally
```

Run some code when a given `try` block of code exits, regardless of how it exits. For example, here is how we can guarantee that an opened file is closed:

```julia
f = open("file")
try
    operate_on_file(f)
finally
    close(f)
end
```

When control leaves the [`try`](https://docs.julialang.org/en/v1/base/base/#try) block (for example, due to a [`return`](https://docs.julialang.org/en/v1/base/base/#return), or just finishing normally), [`close(f)`](https://docs.julialang.org/en/v1/base/io-network/#Base.close) will be executed. If the `try` block exits due to an exception, the exception will continue propagating. A `catch` block may be combined with `try` and `finally` as well. In this case the `finally` block will run after `catch` has handled the error.

When evaluating a `try/catch/else/finally` expression, the value of the entire expression is the value of the last block executed, excluding the `finally` block. For example:

```julia-repl
julia> try
           1
       finally
           2
       end
1

julia> try
           error("")
       catch
           1
       else
           2
       finally
           3
       end
1

julia> try
           0
       catch
           1
       else
           2
       finally
           3
       end
2
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1114-L1170)

**[`quote`](https://docs.julialang.org/en/v1/base/base/#quote) — Keyword**

```julia
quote
```

`quote` creates multiple expression objects in a block without using the explicit [`Expr`](https://docs.julialang.org/en/v1/base/base/#Core.Expr) constructor. For example:

```julia
ex = quote
    x = 1
    y = 2
    x + y
end
```

Unlike the other means of quoting, `:( ... )`, this form introduces `QuoteNode` elements to the expression tree, which must be considered when directly manipulating the tree. For other purposes, `:( ... )` and `quote .. end` blocks are treated identically.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L627-L643)

**[`local`](https://docs.julialang.org/en/v1/base/base/#local) — Keyword**

```julia
local
```

`local` introduces a new local variable. See the [manual section on variable scoping](https://docs.julialang.org/en/v1/manual/variables-and-scoping/#scope-of-variables) for more information.

**Examples**

```julia-repl
julia> function foo(n)
           x = 0
           for i = 1:n
               local x # introduce a loop-local x
               x = i
           end
           x
       end
foo (generic function with 1 method)

julia> foo(10)
0
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L283-L304)

**[`global`](https://docs.julialang.org/en/v1/base/base/#global) — Keyword**

```julia
global
```

`global x` makes `x` in the current scope and its inner scopes refer to the global variable of that name. See the [manual section on variable scoping](https://docs.julialang.org/en/v1/manual/variables-and-scoping/#scope-of-variables) for more information.

**Examples**

```julia-repl
julia> z = 3
3

julia> function foo()
           global z = 6 # use the z variable defined outside foo
       end
foo (generic function with 1 method)

julia> foo()
6

julia> z
6
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L307-L330)

**[`outer`](https://docs.julialang.org/en/v1/base/base/#outer) — Keyword**

```julia
for outer
```

Reuse an existing local variable for iteration in a `for` loop.

See the [manual section on variable scoping](https://docs.julialang.org/en/v1/manual/variables-and-scoping/#scope-of-variables) for more information.

See also [`for`](https://docs.julialang.org/en/v1/base/base/#for).

**Examples**

```julia-repl
julia> function f()
           i = 0
           for i = 1:3
               # empty
           end
           return i
       end;

julia> f()
0
```

```julia-repl
julia> function f()
           i = 0
           for outer i = 1:3
               # empty
           end
           return i
       end;

julia> f()
3
```

```julia-repl
julia> i = 0 # global variable
       for outer i = 1:3
       end
ERROR: syntax: no outer local variable declaration exists for "for outer"
[...]
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L333-L377)

**[`const`](https://docs.julialang.org/en/v1/base/base/#const) — Keyword**

```julia
const
```

`const` is used to declare global variables whose values will not change. In almost all code (and particularly performance sensitive code) global variables should be declared constant in this way.

```julia
const x = 5
```

Multiple variables can be declared within a single `const`:

```julia
const y, z = 7, 11
```

Note that `const` only applies to one `=` operation, therefore `const x = y = 1` declares `x` to be constant but not `y`. On the other hand, `const x = const y = 1` declares both `x` and `y` constant.

Note that "constant-ness" does not extend into mutable containers; only the association between a variable and its value is constant. If `x` is an array or dictionary (for example) you can still modify, add, or remove elements.

In some cases changing the value of a `const` variable gives a warning instead of an error. However, this can produce unpredictable behavior or corrupt the state of your program, and so should be avoided. This feature is intended only for convenience during interactive use.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L783-L812)

**[`struct`](https://docs.julialang.org/en/v1/base/base/#struct) — Keyword**

```julia
struct
```

The most commonly used kind of type in Julia is a struct, specified as a name and a set of fields.

```julia
struct Point
    x
    y
end
```

Fields can have type restrictions, which may be parameterized:

```julia
struct Point{X}
    x::X
    y::Float64
end
```

A struct can also declare an abstract super type via `<:` syntax:

```julia
struct Point <: AbstractPoint
    x
    y
end
```

`struct`s are immutable by default; an instance of one of these types cannot be modified after construction. Use [`mutable struct`](https://docs.julialang.org/en/v1/base/base/#mutable%20struct) instead to declare a type whose instances can be modified.

See the manual section on [Composite Types](https://docs.julialang.org/en/v1/manual/types/#Composite-Types) for more details, such as how to define constructors.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1491-L1528)

**[`mutable struct`](https://docs.julialang.org/en/v1/base/base/#mutable%20struct) — Keyword**

```julia
mutable struct
```

`mutable struct` is similar to [`struct`](https://docs.julialang.org/en/v1/base/base/#struct), but additionally allows the fields of the type to be set after construction.

Individual fields of a mutable struct can be marked as `const` to make them immutable:

```julia
mutable struct Baz
    a::Int
    const b::Float64
end
```

The `const` keyword for fields of mutable structs requires at least Julia 1.8.

See the manual section on [Composite Types](https://docs.julialang.org/en/v1/manual/types/#Composite-Types) for more information.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1531-L1549)

**[`Base.@kwdef`](https://docs.julialang.org/en/v1/base/base/#Base.@kwdef) — Macro**

```julia
@kwdef typedef
```

This is a helper macro that automatically defines a keyword-based constructor for the type declared in the expression `typedef`, which must be a `struct` or `mutable struct` expression. The default argument is supplied by declaring fields of the form `field::T = default` or `field = default`. If no default is provided then the keyword argument becomes a required keyword argument in the resulting type constructor.

Inner constructors can still be defined, but at least one should accept arguments in the same form as the default inner constructor (i.e. one positional argument per field) in order to function correctly with the keyword outer constructor.

`Base.@kwdef` for parametric structs, and structs with supertypes requires at least Julia 1.1.

This macro is exported as of Julia 1.9.

**Examples**

```julia-repl
julia> @kwdef struct Foo
           a::Int = 1         # specified default
           b::String          # required keyword
       end
Foo

julia> Foo(b="hi")
Foo(1, "hi")

julia> Foo()
ERROR: UndefKeywordError: keyword argument `b` not assigned
Stacktrace:
[...]
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/util.jl#L547-L583)

**[`abstract type`](https://docs.julialang.org/en/v1/base/base/#abstract%20type) — Keyword**

```julia
abstract type
```

`abstract type` declares a type that cannot be instantiated, and serves only as a node in the type graph, thereby describing sets of related concrete types: those concrete types which are their descendants. Abstract types form the conceptual hierarchy which makes Julia’s type system more than just a collection of object implementations. For example:

```julia
abstract type Number end
abstract type Real <: Number end
```

[`Number`](https://docs.julialang.org/en/v1/base/numbers/#Core.Number) has no supertype, whereas [`Real`](https://docs.julialang.org/en/v1/base/numbers/#Core.Real) is an abstract subtype of `Number`.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L109-L122)

**[`primitive type`](https://docs.julialang.org/en/v1/base/base/#primitive%20type) — Keyword**

```julia
primitive type
```

`primitive type` declares a concrete type whose data consists only of a series of bits. Classic examples of primitive types are integers and floating-point values. Some example built-in primitive type declarations:

```julia
primitive type Char 32 end
primitive type Bool <: Integer 8 end
```

The number after the name indicates how many bits of storage the type requires. Currently, only sizes that are multiples of 8 bits are supported. The [`Bool`](https://docs.julialang.org/en/v1/base/numbers/#Core.Bool) declaration shows how a primitive type can be optionally declared to be a subtype of some supertype.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L209-L224)

**[`where`](https://docs.julialang.org/en/v1/base/base/#where) — Keyword**

```julia
where
```

The `where` keyword creates a [`UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll) type, which may be thought of as an iterated union of other types, over all values of some variable. For example `Vector{T} where T<:Real` includes all [`Vector`](https://docs.julialang.org/en/v1/base/arrays/#Base.Vector)s where the element type is some kind of `Real` number.

The variable bound defaults to [`Any`](https://docs.julialang.org/en/v1/base/base/#Core.Any) if it is omitted:

```julia
Vector{T} where T    # short for `where T<:Any`
```

Variables can also have lower bounds:

```julia
Vector{T} where T>:Int
Vector{T} where Int<:T<:Real
```

There is also a concise syntax for nested `where` expressions. For example, this:

```julia
Pair{T, S} where S<:Array{T} where T<:Number
```

can be shortened to:

```julia
Pair{T, S} where {T<:Number, S<:Array{T}}
```

This form is often found on method signatures.

Note that in this form, the variables are listed outermost-first. This matches the order in which variables are substituted when a type is "applied" to parameter values using the syntax `T{p1, p2, ...}`.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1562-L1595)

**[`...`](https://docs.julialang.org/en/v1/base/base/#...) — Keyword**

```julia
...
```

The "splat" operator, `...`, represents a sequence of arguments. `...` can be used in function definitions, to indicate that the function accepts an arbitrary number of arguments. `...` can also be used to apply a function to a sequence of arguments.

**Examples**

```julia-repl
julia> add(xs...) = reduce(+, xs)
add (generic function with 1 method)

julia> add(1, 2, 3, 4, 5)
15

julia> add([1, 2, 3]...)
6

julia> add(7, 1:100..., 1000:1100...)
111107
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1240-L1262)

**[`;`](https://docs.julialang.org/en/v1/base/base/#;) — Keyword**

```julia
;
```

Semicolons are used as statement separators and mark the beginning of keyword arguments in function declarations or calls.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L705-L709)

**[`=`](https://docs.julialang.org/en/v1/base/base/#=) — Keyword**

```julia
=
```

`=` is the assignment operator.

- For variable `a` and expression `b`, `a = b` makes `a` refer to the value of `b`.
- For functions `f(x)`, `f(x) = x` defines a new function constant `f`, or adds a new method to `f` if `f` is already defined; this usage is equivalent to `function f(x); x; end`.
- `a[i] = v` calls [`setindex!`](https://docs.julialang.org/en/v1/base/collections/#Base.setindex!)`(a,v,i)`.
- `a.b = c` calls [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!)`(a,:b,c)`.
- Inside a function call, `f(a=b)` passes `b` as the value of keyword argument `a`.
- Inside parentheses with commas, `(a=1,)` constructs a [`NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NamedTuple).

**Examples**

Assigning `a` to `b` does not create a copy of `b`; instead use [`copy`](https://docs.julialang.org/en/v1/base/base/#Base.copy) or [`deepcopy`](https://docs.julialang.org/en/v1/base/base/#Base.deepcopy).

```julia-repl
julia> b = [1]; a = b; b[1] = 2; a
1-element Vector{Int64}:
 2

julia> b = [1]; a = copy(b); b[1] = 2; a
1-element Vector{Int64}:
 1
```

Collections passed to functions are also not copied. Functions can modify (mutate) the contents of the objects their arguments refer to. (The names of functions which do this are conventionally suffixed with '!'.)

```julia-repl
julia> function f!(x); x[:] .+= 1; end
f! (generic function with 1 method)

julia> a = [1]; f!(a); a
1-element Vector{Int64}:
 2
```

Assignment can operate on multiple variables in parallel, taking values from an iterable:

```julia-repl
julia> a, b = 4, 5
(4, 5)

julia> a, b = 1:3
1:3

julia> a, b
(1, 2)
```

Assignment can operate on multiple variables in series, and will return the value of the right-hand-most expression:

```julia-repl
julia> a = [1]; b = [2]; c = [3]; a = b = c
1-element Vector{Int64}:
 3

julia> b[1] = 2; a, b, c
([2], [2], [2])
```

Assignment at out-of-bounds indices does not grow a collection. If the collection is a [`Vector`](https://docs.julialang.org/en/v1/base/arrays/#Base.Vector) it can instead be grown with [`push!`](https://docs.julialang.org/en/v1/base/collections/#Base.push!) or [`append!`](https://docs.julialang.org/en/v1/base/collections/#Base.append!).

```julia-repl
julia> a = [1, 1]; a[3] = 2
ERROR: BoundsError: attempt to access 2-element Vector{Int64} at index [3]
[...]

julia> push!(a, 2, 3)
4-element Vector{Int64}:
 1
 1
 2
 3
```

Assigning `[]` does not eliminate elements from a collection; instead use [`filter!`](https://docs.julialang.org/en/v1/base/collections/#Base.filter!).

```julia-repl
julia> a = collect(1:3); a[a .<= 1] = []
ERROR: DimensionMismatch: tried to assign 0 elements to 1 destinations
[...]

julia> filter!(x -> x > 1, a) # in-place & thus more efficient than a = a[a .> 1]
2-element Vector{Int64}:
 2
 3
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L393-L475)

**[`?:`](https://docs.julialang.org/en/v1/base/base/#?:) — Keyword**

```julia
a ? b : c
```

Short form for conditionals; read "if `a`, evaluate `b` otherwise evaluate `c`". Also known as the [ternary operator](https://en.wikipedia.org/wiki/%3F:).

This syntax is equivalent to `if a; b else c end`, but is often used to emphasize the value `b`-or-`c` which is being used as part of a larger expression, rather than the side effects that evaluating `b` or `c` may have.

See the manual section on [control flow](https://docs.julialang.org/en/v1/manual/control-flow/#man-conditional-evaluation) for more details.

**Examples**

```julia-repl
julia> x = 1; y = 2;

julia> x > y ? println("x is larger") : println("x is not larger")
x is not larger

julia> x > y ? "x is larger" : x == y ? "x and y are equal" : "y is larger"
"y is larger"
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L937-L959)

**[`.=`](https://docs.julialang.org/en/v1/base/base/#.=) — Keyword**

```julia
.=
```

Perform broadcasted assignment. The right-side argument is expanded as in [`broadcast`](https://docs.julialang.org/en/v1/base/arrays/#Base.Broadcast.broadcast) and then assigned into the left-side argument in-place. Fuses with other dotted operators in the same expression; i.e. the whole assignment expression is converted into a single loop.

`A .= B` is similar to `broadcast!(identity, A, B)`.

**Examples**

```julia-repl
julia> A = zeros(4, 4); B = [1, 2, 3, 4];

julia> A .= B
4×4 Matrix{Float64}:
 1.0  1.0  1.0  1.0
 2.0  2.0  2.0  2.0
 3.0  3.0  3.0  3.0
 4.0  4.0  4.0  4.0

julia> A
4×4 Matrix{Float64}:
 1.0  1.0  1.0  1.0
 2.0  2.0  2.0  2.0
 3.0  3.0  3.0  3.0
 4.0  4.0  4.0  4.0
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L478-L506)

**[`.`](https://docs.julialang.org/en/v1/base/base/#.) — Keyword**

```julia
.
```

The dot operator is used to access fields or properties of objects and access variables defined inside modules.

In general, `a.b` calls `getproperty(a, :b)` (see [`getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty)).

**Examples**

```julia-repl
julia> z = 1 + 2im; z.im
2

julia> Iterators.product
product (generic function with 1 method)
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L509-L525)

**[`->`](https://docs.julialang.org/en/v1/base/base/#-%3E) — Keyword**

```julia
x -> y
```

Create an anonymous function mapping argument(s) `x` to the function body `y`.

```julia-repl
julia> f = x -> x^2 + 2x - 1
#1 (generic function with 1 method)

julia> f(2)
7
```

Anonymous functions can also be defined for multiple arguments.

```julia-repl
julia> g = (x,y) -> x^2 + y^2
#2 (generic function with 1 method)

julia> g(2,3)
13
```

See the manual section on [anonymous functions](https://docs.julialang.org/en/v1/manual/functions/#man-anonymous-functions) for more details.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L837-L860)

**[`Base.:(:)`](https://docs.julialang.org/en/v1/base/base/#Base.:%28:%29) — Function**

```julia
:expr
```

Quote an expression `expr`, returning the abstract syntax tree (AST) of `expr`. The AST may be of type `Expr`, `Symbol`, or a literal value. The syntax `:identifier` evaluates to a `Symbol`.

See also: [`Expr`](https://docs.julialang.org/en/v1/base/base/#Core.Expr), [`Symbol`](https://docs.julialang.org/en/v1/base/base/#Core.Symbol), [`Meta.parse`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.parse-Tuple{AbstractString,%20Int64})

**Examples**

```julia-repl
julia> expr = :(a = b + 2*x)
:(a = b + 2x)

julia> sym = :some_identifier
:some_identifier

julia> value = :0xff
0xff

julia> typeof((expr, sym, value))
Tuple{Expr, Symbol, UInt8}
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L740-L763)

**[`::`](https://docs.julialang.org/en/v1/base/base/#::) — Keyword**

```julia
::
```

The `::` operator either asserts that a value has the given type, or declares that a local variable or function return always has the given type.

Given `expression::T`, `expression` is first evaluated. If the result is of type `T`, the value is simply returned. Otherwise, a [`TypeError`](https://docs.julialang.org/en/v1/base/base/#Core.TypeError) is thrown.

In local scope, the syntax `local x::T` or `x::T = expression` declares that local variable `x` always has type `T`. When a value is assigned to the variable, it will be converted to type `T` by calling [`convert`](https://docs.julialang.org/en/v1/base/base/#Base.convert).

In a method declaration, the syntax `function f(x)::T` causes any value returned by the method to be converted to type `T`.

See the manual section on [Type Declarations](https://docs.julialang.org/en/v1/manual/types/#Type-Declarations).

**Examples**

```julia-repl
julia> (1+2)::AbstractFloat
ERROR: TypeError: typeassert: expected AbstractFloat, got a value of type Int64

julia> (1+2)::Int
3

julia> let
           local x::Int
           x = 2.0
           x
       end
2
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3480-L3513)

**[`[]`](https://docs.julialang.org/en/v1/base/base/#[]) — Keyword**

```julia
[]
```

Square brackets are used for [indexing](https://docs.julialang.org/en/v1/manual/arrays/#man-array-indexing) ([`getindex`](https://docs.julialang.org/en/v1/base/collections/#Base.getindex)), [indexed assignment](https://docs.julialang.org/en/v1/manual/arrays/#man-indexed-assignment) ([`setindex!`](https://docs.julialang.org/en/v1/base/collections/#Base.setindex!)), [array literals](https://docs.julialang.org/en/v1/manual/arrays/#man-array-literals) ([`Base.vect`](https://docs.julialang.org/en/v1/base/arrays/#Base.vect)), [array concatenation](https://docs.julialang.org/en/v1/manual/arrays/#man-array-concatenation) ([`vcat`](https://docs.julialang.org/en/v1/base/arrays/#Base.vcat), [`hcat`](https://docs.julialang.org/en/v1/base/arrays/#Base.hcat), [`hvcat`](https://docs.julialang.org/en/v1/base/arrays/#Base.hvcat), [`hvncat`](https://docs.julialang.org/en/v1/base/arrays/#Base.hvncat)), and [array comprehensions](https://docs.julialang.org/en/v1/manual/arrays/#man-comprehensions) ([`collect`](https://docs.julialang.org/en/v1/base/collections/#Base.collect-Tuple{Any})).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L673-L681)

## [Standard Modules](https://docs.julialang.org/en/v1/base/base/#standard-modules)

**[`Main`](https://docs.julialang.org/en/v1/base/base/#Main) — Module**

```julia
Main
```

`Main` is the top-level module, and Julia starts with `Main` set as the current module. Variables defined at the prompt go in `Main`, and `varinfo` lists variables in `Main`.

```julia-repl
julia> @__MODULE__
Main
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3817-L3825)

**[`Core`](https://docs.julialang.org/en/v1/base/base/#Core) — Module**

```julia
Core
```

`Core` is the module that contains all identifiers considered "built in" to the language, i.e. part of the core language and not libraries. Every module implicitly specifies `using Core`, since you can't do anything without those definitions.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3810-L3814)

**[`Base`](https://docs.julialang.org/en/v1/base/base/#Base) — Module**

```julia
Base
```

The base library of Julia. `Base` is a module that contains basic functionality (the contents of `base/`). All modules implicitly contain `using Base`, since this is needed in the vast majority of cases.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3828-L3832)

## [Base Submodules](https://docs.julialang.org/en/v1/base/base/#base-submodules)

**[`Base.Broadcast`](https://docs.julialang.org/en/v1/base/base/#Base.Broadcast) — Module**

```julia
Base.Broadcast
```

Module containing the broadcasting implementation.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/broadcast.jl#L3-L7)

**[`Base.Docs`](https://docs.julialang.org/en/v1/base/base/#Base.Docs) — Module**

```julia
Docs
```

The `Docs` module provides the [`@doc`](https://docs.julialang.org/en/v1/base/base/#Core.@doc) macro which can be used to set and retrieve documentation metadata for Julia objects.

Please see the manual section on [documentation](https://docs.julialang.org/en/v1/manual/documentation/#man-documentation) for more information.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/Docs.jl#L3-L11)

**[`Base.Iterators`](https://docs.julialang.org/en/v1/base/base/#Base.Iterators) — Module**

Methods for working with Iterators.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/iterators.jl#L3-L5)

**[`Base.Libc`](https://docs.julialang.org/en/v1/base/base/#Base.Libc) — Module**

Interface to libc, the C standard library.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/libc.jl#L4-L6)

**[`Base.Meta`](https://docs.julialang.org/en/v1/base/base/#Base.Meta) — Module**

Convenience functions for metaprogramming.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L3-L5)

**[`Base.StackTraces`](https://docs.julialang.org/en/v1/base/base/#Base.StackTraces) — Module**

Tools for collecting and manipulating stack traces. Mainly used for building errors.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/stacktraces.jl#L3-L5)

**[`Base.Sys`](https://docs.julialang.org/en/v1/base/base/#Base.Sys) — Module**

Provide methods for retrieving information about hardware and the operating system.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L4-L6)

**[`Base.Threads`](https://docs.julialang.org/en/v1/base/base/#Base.Threads) — Module**

Multithreading support.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/threads.jl#L3-L5)

**[`Base.GC`](https://docs.julialang.org/en/v1/base/base/#Base.GC) — Module**

```julia
Base.GC
```

Module with garbage collection utilities.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L105-L109)

## [All Objects](https://docs.julialang.org/en/v1/base/base/#All-Objects)

**[`Core.:(===)`](https://docs.julialang.org/en/v1/base/base/#Core.:%28===%29) — Function**

```julia
===(x,y)::Bool
≡(x,y)::Bool
```

Determine whether `x` and `y` are identical, in the sense that no program could distinguish them. First the types of `x` and `y` are compared. If those are identical, mutable objects are compared by address in memory and immutable objects (such as numbers) are compared by contents at the bit level. This function is sometimes called "egal". It always returns a `Bool` value.

**Examples**

```julia-repl
julia> a = [1, 2]; b = [1, 2];

julia> a == b
true

julia> a === b
false

julia> a === a
true
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L324-L347)

**[`Core.isa`](https://docs.julialang.org/en/v1/base/base/#Core.isa) — Function**

```julia
isa(x, type)::Bool
```

Determine whether `x` is of the given `type`. Can also be used as an infix operator, e.g. `x isa type`.

**Examples**

```julia-repl
julia> isa(1, Int)
true

julia> isa(1, Matrix)
false

julia> isa(1, Char)
false

julia> isa(1, Number)
true

julia> 1 isa Number
true
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2154-L2177)

**[`Base.isequal`](https://docs.julialang.org/en/v1/base/base/#Base.isequal) — Function**

```julia
isequal(x)
```

Create a function that compares its argument to `x` using [`isequal`](https://docs.julialang.org/en/v1/base/base/#Base.isequal), i.e. a function equivalent to `y -> isequal(y, x)`.

The returned function is of type `Base.Fix2{typeof(isequal)}`, which can be used to implement specialized methods.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1219-L1227)

```julia
isequal(x, y)::Bool
```

Similar to [`==`](https://docs.julialang.org/en/v1/base/math/#Base.:%28==%29), except for the treatment of floating point numbers and of missing values. `isequal` treats all floating-point `NaN` values as equal to each other, treats `-0.0` as unequal to `0.0`, and [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing) as equal to `missing`. Always returns a `Bool` value.

`isequal` is an equivalence relation - it is reflexive (`===` implies `isequal`), symmetric (`isequal(a, b)` implies `isequal(b, a)`) and transitive (`isequal(a, b)` and `isequal(b, c)` implies `isequal(a, c)`).

**Implementation**

The default implementation of `isequal` calls `==`, so a type that does not involve floating-point values generally only needs to define `==`.

`isequal` is the comparison function used by hash tables (`Dict`). `isequal(x,y)` must imply that `hash(x) == hash(y)`.

This typically means that types for which a custom `==` or `isequal` method exists must implement a corresponding [`hash`](https://docs.julialang.org/en/v1/base/base/#Base.hash) method (and vice versa). Collections typically implement `isequal` by calling `isequal` recursively on all contents.

Furthermore, `isequal` is linked with [`isless`](https://docs.julialang.org/en/v1/base/base/#Base.isless), and they work together to define a fixed total ordering, where exactly one of `isequal(x, y)`, `isless(x, y)`, or `isless(y, x)` must be `true` (and the other two `false`).

Scalar types generally do not need to implement `isequal` separate from `==`, unless they represent floating-point numbers amenable to a more efficient implementation than that provided as a generic fallback (based on `isnan`, `signbit`, and `==`).

**Examples**

```julia-repl
julia> isequal([1., NaN], [1., NaN])
true

julia> [1., NaN] == [1., NaN]
false

julia> 0.0 == -0.0
true

julia> isequal(0.0, -0.0)
false

julia> missing == missing
missing

julia> isequal(missing, missing)
true
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L126-L177)

**[`Base.isless`](https://docs.julialang.org/en/v1/base/base/#Base.isless) — Function**

```julia
isless(x, y)
```

Test whether `x` is less than `y`, according to a fixed total order (defined together with [`isequal`](https://docs.julialang.org/en/v1/base/base/#Base.isequal)). `isless` is not defined for pairs `(x, y)` of all types. However, if it is defined, it is expected to satisfy the following:

- If `isless(x, y)` is defined, then so is `isless(y, x)` and `isequal(x, y)`, and exactly one of those three yields `true`.
- The relation defined by `isless` is transitive, i.e., `isless(x, y) && isless(y, z)` implies `isless(x, z)`.

Values that are normally unordered, such as `NaN`, are ordered after regular values. [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing) values are ordered last.

This is the default comparison used by [`sort!`](https://docs.julialang.org/en/v1/base/sort/#Base.sort!).

**Implementation**

Non-numeric types with a total order should implement this function. Numeric types only need to implement it if they have special values such as `NaN`. Types with a partial order should implement [`<`](https://docs.julialang.org/en/v1/base/math/#Base.:%3C). See the documentation on [Alternate Orderings](https://docs.julialang.org/en/v1/base/sort/#Alternate-Orderings) for how to define alternate ordering methods that can be used in sorting and related functions.

**Examples**

```julia-repl
julia> isless(1, 3)
true

julia> isless("Red", "Blue")
false
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L187-L219)

**[`Base.ispositive`](https://docs.julialang.org/en/v1/base/base/#Base.ispositive) — Function**

```julia
ispositive(x)
```

Test whether `x > 0`. See also [`isnegative`](https://docs.julialang.org/en/v1/base/base/#Base.isnegative).

This function requires at least Julia 1.13.

**Examples**

```julia-repl
julia> ispositive(-4.0)
false

julia> ispositive(99)
true

julia> ispositive(0.0)
false
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/number.jl#L139-L158)

**[`Base.isnegative`](https://docs.julialang.org/en/v1/base/base/#Base.isnegative) — Function**

```julia
isnegative(x)
```

Test whether `x < 0`. See also [`ispositive`](https://docs.julialang.org/en/v1/base/base/#Base.ispositive).

This function requires at least Julia 1.13.

**Examples**

```julia-repl
julia> isnegative(-4.0)
true

julia> isnegative(99)
false

julia> isnegative(-0.0)
false
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/number.jl#L161-L180)

**[`Base.isunordered`](https://docs.julialang.org/en/v1/base/base/#Base.isunordered) — Function**

```julia
isunordered(x)
```

Return `true` if `x` is a value that is not orderable according to [`<`](https://docs.julialang.org/en/v1/base/math/#Base.:%3C), such as `NaN` or `missing`.

The values that evaluate to `true` with this predicate may be orderable with respect to other orderings such as [`isless`](https://docs.julialang.org/en/v1/base/base/#Base.isless).

This function requires Julia 1.7 or later.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L279-L290)

**[`Base.ifelse`](https://docs.julialang.org/en/v1/base/base/#Base.ifelse) — Function**

```julia
ifelse(condition::Bool, x, y)
```

Return `x` if `condition` is `true`, otherwise return `y`. This differs from `?` or `if` in that it is an ordinary function, so all the arguments are evaluated first. In some cases, using `ifelse` instead of an `if` statement can eliminate the branch in generated code and provide higher performance in tight loops.

**Examples**

```julia-repl
julia> ifelse(1 > 2, 1, 2)
2
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L840-L853)

**[`Core.typeassert`](https://docs.julialang.org/en/v1/base/base/#Core.typeassert) — Function**

```julia
typeassert(x, type)
```

Throw a [`TypeError`](https://docs.julialang.org/en/v1/base/base/#Core.TypeError) unless `x isa type`. The syntax `x::type` calls this function.

**Examples**

```julia-repl
julia> typeassert(2.5, Int)
ERROR: TypeError: in typeassert, expected Int64, got a value of type Float64
Stacktrace:
[...]
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3628-L3641)

**[`Core.typeof`](https://docs.julialang.org/en/v1/base/base/#Core.typeof) — Function**

```julia
typeof(x)
```

Get the concrete type of `x`.

See also [`eltype`](https://docs.julialang.org/en/v1/base/collections/#Base.eltype).

**Examples**

```julia-repl
julia> a = 1//2;

julia> typeof(a)
Rational{Int64}

julia> M = [1 2; 3.5 4];

julia> typeof(M)
Matrix{Float64} (alias for Array{Float64, 2})
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2838-L2857)

**[`Core.tuple`](https://docs.julialang.org/en/v1/base/base/#Core.tuple) — Function**

```julia
tuple(xs...)
```

Construct a tuple of the given objects.

See also [`Tuple`](https://docs.julialang.org/en/v1/base/base/#Core.Tuple), [`ntuple`](https://docs.julialang.org/en/v1/base/base/#Base.ntuple), [`NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NamedTuple).

**Examples**

```julia-repl
julia> tuple(1, 'b', pi)
(1, 'b', π)

julia> ans === (1, 'b', π)
true

julia> Tuple(Real[1, 2, pi])  # takes a collection
(1, 2, π)
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2463-L2481)

**[`Base.ntuple`](https://docs.julialang.org/en/v1/base/base/#Base.ntuple) — Function**

```julia
ntuple(f, ::Val{N})
```

Create a tuple of length `N`, computing each element as `f(i)`, where `i` is the index of the element. By taking a `Val(N)` argument, it is possible that this version of ntuple may generate more efficient code than the version taking the length as an integer. But `ntuple(f, N)` is preferable to `ntuple(f, Val(N))` in cases where `N` cannot be determined at compile time.

**Examples**

```julia-repl
julia> ntuple(i -> 2*i, Val(4))
(2, 4, 6, 8)
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/ntuple.jl#L48-L64)

```julia
ntuple(f, n::Integer)
```

Create a tuple of length `n`, computing each element as `f(i)`, where `i` is the index of the element.

**Examples**

```julia-repl
julia> ntuple(i -> 2*i, 4)
(2, 4, 6, 8)
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/ntuple.jl#L5-L16)

**[`Base.objectid`](https://docs.julialang.org/en/v1/base/base/#Base.objectid) — Function**

```julia
objectid(x)::UInt
```

Get a hash value for `x` based on object identity. This value is not unique nor stable between Julia processes or versions.

If `x === y` then `objectid(x) == objectid(y)`, and usually when `x !== y`, `objectid(x) != objectid(y)`.

See also [`hash`](https://docs.julialang.org/en/v1/base/base/#Base.hash), [`IdDict`](https://docs.julialang.org/en/v1/base/collections/#Base.IdDict).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L889-L898)

**[`Base.hash`](https://docs.julialang.org/en/v1/base/base/#Base.hash) — Function**

```julia
hash(x[, h::UInt])::UInt
```

Compute an integer hash code such that `isequal(x,y)` implies `isequal(hash(x), hash(y))`. The optional second argument `h` is another hash code to be mixed with the result.

New types should implement the 2-argument form, typically by calling the 2-argument `hash` method recursively in order to mix hashes of the contents with each other (and with `h`). Typically, any type that implements `hash` should also implement its own [`==`](https://docs.julialang.org/en/v1/base/math/#Base.:%28==%29) (hence [`isequal`](https://docs.julialang.org/en/v1/base/base/#Base.isequal)) to guarantee the property mentioned above.

The hash value may change when a new Julia process is started.

When implementing the 2-argument form, the second argument `h` should *not* be given a default value such `h = UInt(0)` as this will implicitly create a 1-argument method that is more specific than the fallback (see [Note on Optional and keyword Arguments](https://docs.julialang.org/en/v1/manual/methods/#Note-on-Optional-and-keyword-Arguments)), but potentially with the wrong seed, causing hash inconsistencies.

```julia-repl
julia> a = hash(10)
0x759d18cc5346a65f

julia> hash(10, a) # only use the output of another hash function as the second argument
0x03158cd61b1b0bd1
```

See also: [`objectid`](https://docs.julialang.org/en/v1/base/base/#Base.objectid), [`Dict`](https://docs.julialang.org/en/v1/base/collections/#Base.Dict), [`Set`](https://docs.julialang.org/en/v1/base/collections/#Base.Set).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/hashing.jl#L11-L39)

**[`Base.finalizer`](https://docs.julialang.org/en/v1/base/base/#Base.finalizer) — Function**

```julia
finalizer(f, x)
```

Register a function `f(x)` to be called when there are no program-accessible references to `x`, and return `x`. The type of `x` must be a `mutable struct`, otherwise the function will throw.

`f` must not cause a task switch, which excludes most I/O operations such as `println`. Using the `@async` macro (to defer context switching to outside of the finalizer) or `ccall` to directly invoke IO functions in C may be helpful for debugging purposes.

Note that there is no guaranteed world age for the execution of `f`. It may be called in the world age in which the finalizer was registered or any later world age.

**Examples**

```julia
finalizer(my_mutable_struct) do x
    @async println("Finalizing $x.")
end

finalizer(my_mutable_struct) do x
    ccall(:jl_safe_printf, Cvoid, (Cstring, Cstring), "Finalizing %s.", repr(x))
end
```

A finalizer may be registered at object construction. In the following example note that we implicitly rely on the finalizer returning the newly created mutable struct `x`.

```julia
mutable struct MyMutableStruct
    bar
    function MyMutableStruct(bar)
        x = new(bar)
        f(t) = @async println("Finalizing $t.")
        finalizer(f, x)
    end
end
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L45-L83)

**[`Base.finalize`](https://docs.julialang.org/en/v1/base/base/#Base.finalize) — Function**

```julia
finalize(x)
```

Immediately run finalizers registered for object `x`.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L97-L101)

**[`Base.copy`](https://docs.julialang.org/en/v1/base/base/#Base.copy) — Function**

```julia
copy(x)
```

Create a shallow copy of `x`: the outer structure is copied, but not all internal values. For example, copying an array produces a new array with identically-same elements as the original.

See also [`copy!`](https://docs.julialang.org/en/v1/base/arrays/#Base.copy!), [`copyto!`](https://docs.julialang.org/en/v1/base/c/#Base.copyto!), [`deepcopy`](https://docs.julialang.org/en/v1/base/base/#Base.deepcopy).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/array.jl#L368-L376)

**[`Base.deepcopy`](https://docs.julialang.org/en/v1/base/base/#Base.deepcopy) — Function**

```julia
deepcopy(x)
```

Create a deep copy of `x`: everything is copied recursively, resulting in a fully independent object. For example, deep-copying an array creates deep copies of all the objects it contains and produces a new array with the consistent relationship structure (e.g., if the first two elements are the same object in the original array, the first two elements of the new array will also be the same `deepcopy`ed object). Calling `deepcopy` on an object should generally have the same effect as serializing and then deserializing it.

While it isn't normally necessary, user-defined types can override the default `deepcopy` behavior by defining a specialized version of the function `deepcopy_internal(x::T, dict::IdDict)` (which shouldn't otherwise be used), where `T` is the type to be specialized for, and `dict` keeps track of objects copied so far within the recursion. Within the definition, `deepcopy_internal` should be used in place of `deepcopy`, and the `dict` variable should be updated as appropriate before returning.

It is better to avoid this function in favor of custom `copy` methods or use-case-specific copying functions. `deepcopy` is slow and can easily copy too many objects, or generate an object that violates invariants, since it does not respect abstraction boundaries.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/deepcopy.jl#L8-L31)

**[`Base.getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty) — Function**

```julia
getproperty(value, name::Symbol)
getproperty(value, name::Symbol, order::Symbol)
```

The syntax `a.b` calls `getproperty(a, :b)`. The syntax `@atomic order a.b` calls `getproperty(a, :b, :order)` and the syntax `@atomic a.b` calls `getproperty(a, :b, :sequentially_consistent)`.

**Examples**

```julia-repl
julia> struct MyType{T <: Number}
           x::T
       end

julia> function Base.getproperty(obj::MyType, sym::Symbol)
           if sym === :special
               return obj.x + 1
           else # fallback to getfield
               return getfield(obj, sym)
           end
       end

julia> obj = MyType(1);

julia> obj.special
2

julia> obj.x
1
```

One should overload `getproperty` only when necessary, as it can be confusing if the behavior of the syntax `obj.f` is unusual. Also note that using methods is often preferable. See also this style guide documentation for more information: [Prefer exported methods over direct field access](https://docs.julialang.org/en/v1/manual/style-guide/#Prefer-exported-methods-over-direct-field-access).

See also [`getfield`](https://docs.julialang.org/en/v1/base/base/#Core.getfield), [`propertynames`](https://docs.julialang.org/en/v1/base/base/#Base.propertynames) and [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3644-L3683)

**[`Base.setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!) — Function**

```julia
setproperty!(value, name::Symbol, x)
setproperty!(value, name::Symbol, x, order::Symbol)
```

The syntax `a.b = c` calls `setproperty!(a, :b, c)`. The syntax `@atomic order a.b = c` calls `setproperty!(a, :b, c, :order)` and the syntax `@atomic a.b = c` calls `setproperty!(a, :b, c, :sequentially_consistent)`.

`setproperty!` on modules requires at least Julia 1.8.

See also [`setfield!`](https://docs.julialang.org/en/v1/base/base/#Core.setfield!), [`propertynames`](https://docs.julialang.org/en/v1/base/base/#Base.propertynames) and [`getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3686-L3700)

**[`Base.replaceproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.replaceproperty!) — Function**

```julia
replaceproperty!(x, f::Symbol, expected, desired, success_order::Symbol=:not_atomic, fail_order::Symbol=success_order)
```

Perform a compare-and-swap operation on `x.f` from `expected` to `desired`, per egal. The syntax `@atomicreplace x.f expected => desired` can be used instead of the function call form.

See also [`replacefield!`](https://docs.julialang.org/en/v1/base/base/#Core.replacefield!) [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!), [`setpropertyonce!`](https://docs.julialang.org/en/v1/base/base/#Base.setpropertyonce!).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3731-L3741)

**[`Base.swapproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.swapproperty!) — Function**

```julia
swapproperty!(x, f::Symbol, v, order::Symbol=:not_atomic)
```

The syntax `@atomic a.b, _ = c, a.b` returns `(c, swapproperty!(a, :b, c, :sequentially_consistent))`, where there must be one `getproperty` expression common to both sides.

See also [`swapfield!`](https://docs.julialang.org/en/v1/base/base/#Core.swapfield!) and [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3703-L3711)

**[`Base.modifyproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.modifyproperty!) — Function**

```julia
modifyproperty!(x, f::Symbol, op, v, order::Symbol=:not_atomic)
```

The syntax `@atomic op(x.f, v)` (and its equivalent `@atomic x.f op v`) returns `modifyproperty!(x, :f, op, v, :sequentially_consistent)`, where the first argument must be a `getproperty` expression and is modified atomically.

Invocation of `op(getproperty(x, f), v)` must return a value that can be stored in the field `f` of the object `x` by default. In particular, unlike the default behavior of [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!), the `convert` function is not called automatically.

See also [`modifyfield!`](https://docs.julialang.org/en/v1/base/base/#Core.modifyfield!) and [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3714-L3728)

**[`Base.setpropertyonce!`](https://docs.julialang.org/en/v1/base/base/#Base.setpropertyonce!) — Function**

```julia
setpropertyonce!(x, f::Symbol, value, success_order::Symbol=:not_atomic, fail_order::Symbol=success_order)
```

Perform a compare-and-swap operation on `x.f` to set it to `value` if previously unset. The syntax `@atomiconce x.f = value` can be used instead of the function call form.

See also [`setfieldonce!`](https://docs.julialang.org/en/v1/base/base/#Core.replacefield!), [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!), [`replaceproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.replaceproperty!).

This function requires Julia 1.11 or later.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3744-L3756)

**[`Base.propertynames`](https://docs.julialang.org/en/v1/base/base/#Base.propertynames) — Function**

```julia
propertynames(x, private=false)
```

Get a tuple or a vector of the properties (`x.property`) of an object `x`. This is typically the same as [`fieldnames(typeof(x))`](https://docs.julialang.org/en/v1/base/base/#Base.fieldnames), but types that overload [`getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty) should generally overload `propertynames` as well to get the properties of an instance of the type.

`propertynames(x)` may return only "public" property names that are part of the documented interface of `x`. If you want it to also return "private" property names intended for internal use, pass `true` for the optional second argument. REPL tab completion on `x.` shows only the `private=false` properties.

See also: [`hasproperty`](https://docs.julialang.org/en/v1/base/base/#Base.hasproperty), [`hasfield`](https://docs.julialang.org/en/v1/base/base/#Base.hasfield).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1473-L1487)

**[`Base.hasproperty`](https://docs.julialang.org/en/v1/base/base/#Base.hasproperty) — Function**

```julia
hasproperty(x, s::Symbol)
```

Return a boolean indicating whether the object `x` has `s` as one of its own properties.

This function requires at least Julia 1.2.

See also: [`propertynames`](https://docs.julialang.org/en/v1/base/base/#Base.propertynames), [`hasfield`](https://docs.julialang.org/en/v1/base/base/#Base.hasfield).

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1493-L1502)

**[`Core.getfield`](https://docs.julialang.org/en/v1/base/base/#Core.getfield) — Function**

```julia
getfield(value, name::Symbol, [order::Symbol], [boundscheck::Bool=true])
getfield(value, i::Int, [order::Symbol], [boundscheck::Bool=true])
```

Extract a field from a composite `value` by name or position.

Optionally, an ordering can be defined for the operation. If the field was declared `@atomic`, the specification is strongly recommended to be compatible with the stores to that location. Otherwise, if not declared as `@atomic`, this parameter must be `:not_atomic` if specified.

The bounds check may be disabled, in which case the behavior of this function is undefined if `i` is out of bounds.

See also [`getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty) and [`fieldnames`](https://docs.julialang.org/en/v1/base/base/#Base.fieldnames).

**Examples**

```julia-repl
julia> a = 1//2
1//2

julia> getfield(a, :num)
1

julia> a.num
1

julia> getfield(a, 1)
1
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2484-L2514)

**[`Core.setfield!`](https://docs.julialang.org/en/v1/base/base/#Core.setfield!) — Function**

```julia
setfield!(value, name::Symbol, x, [order::Symbol])
setfield!(value, i::Int, x, [order::Symbol])
```

Assign `x` to a named field in `value` of composite type. The `value` must be mutable and `x` must be a subtype of `fieldtype(typeof(value), name)`. Additionally, an ordering can be specified for this operation. If the field was declared `@atomic`, this specification is mandatory. Otherwise, if not declared as `@atomic`, it must be `:not_atomic` if specified. See also [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!).

**Examples**

```julia-repl
julia> mutable struct MyMutableStruct
           field::Int
       end

julia> a = MyMutableStruct(1);

julia> setfield!(a, :field, 2);

julia> getfield(a, :field)
2

julia> a = 1//2
1//2

julia> setfield!(a, :num, 3);
ERROR: setfield!: immutable struct of type Rational cannot be changed
```

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2517-L2547)

**[`Core.modifyfield!`](https://docs.julialang.org/en/v1/base/base/#Core.modifyfield!) — Function**

```julia
modifyfield!(value, name::Symbol, op, x, [order::Symbol])::Pair
modifyfield!(value, i::Int, op, x, [order::Symbol])::Pair
```

Atomically perform the operations to get and set a field after applying the function `op`.

```julia
y = getfield(value, name)
z = op(y, x)
setfield!(value, name, z)
return y => z
```

If supported by the hardware (for example, atomic increment), this may be optimized to the appropriate hardware instruction, otherwise it'll use a loop.

This function requires Julia 1.7 or later.

[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2565-L2582)

**[`Core.replacefield!`](https://docs.julialang.org/en/v1/base/base/#Core.replacefield!) — Function**

```julia
replacefield!(value, name::Symbol, expected, desired,
              [success_order::Symbol, [fail_order::Symbol=success_order]) -> (; old, success::Bool)\
replacefield!(value, i::Int, expected, desired,\
              [success_order::Symbol, [fail_order::Symbol=success_order]) -> (; old, success::Bool)\
```\
\
Atomically perform the operations to get and conditionally set a field to a given value.\
\
```julia\
y = getfield(value, name, fail_order)\
ok = y === expected\
if ok\
    setfield!(value, name, desired, success_order)\
end\
return (; old = y, success = ok)\
```\
\
If supported by the hardware, this may be optimized to the appropriate hardware instruction, otherwise it'll use a loop.\
\
This function requires Julia 1.7 or later.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2585-L2606)\
\
**[`Core.swapfield!`](https://docs.julialang.org/en/v1/base/base/#Core.swapfield!) — Function**\
\
```julia\
swapfield!(value, name::Symbol, x, [order::Symbol])\
swapfield!(value, i::Int, x, [order::Symbol])\
```\
\
Atomically perform the operations to simultaneously get and set a field:\
\
```julia\
y = getfield(value, name)\
setfield!(value, name, x)\
return y\
```\
\
This function requires Julia 1.7 or later.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2550-L2562)\
\
**[`Core.setfieldonce!`](https://docs.julialang.org/en/v1/base/base/#Core.setfieldonce!) — Function**\
\
```julia\
setfieldonce!(value, name::Union{Int,Symbol}, desired,\
              [success_order::Symbol, [fail_order::Symbol=success_order]) -> success::Bool\
```\
\
Atomically perform the operations to set a field to a given value, only if it was previously not set.\
\
```julia\
ok = !isdefined(value, name, fail_order)\
if ok\
    setfield!(value, name, desired, success_order)\
end\
return ok\
```\
\
This function requires Julia 1.11 or later.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2609-L2624)\
\
**[`Core.isdefined`](https://docs.julialang.org/en/v1/base/base/#Core.isdefined) — Function**\
\
```julia\
isdefined(m::Module, s::Symbol, [order::Symbol])\
isdefined(object, s::Symbol, [order::Symbol])\
isdefined(object, index::Int, [order::Symbol])\
```\
\
Tests whether a global variable or object field is defined. The arguments can be a module and a symbol or a composite object and field name (as a symbol) or index. Optionally, an ordering can be defined for the operation. If the field was declared `@atomic`, the specification is strongly recommended to be compatible with the stores to that location. Otherwise, if not declared as `@atomic`, this parameter must be `:not_atomic` if specified.\
\
To test whether an array element is defined, use [`isassigned`](https://docs.julialang.org/en/v1/base/arrays/#Base.isassigned) instead.\
\
The global variable variant is supported for compatibility with older julia releases. For new code, prefer [`isdefinedglobal`](https://docs.julialang.org/en/v1/base/base/#Core.isdefinedglobal).\
\
See also [`@isdefined`](https://docs.julialang.org/en/v1/base/base/#Base.@isdefined).\
\
**Examples**\
\
```julia-repl\
julia> isdefined(Base, :sum)\
true\
\
julia> isdefined(Base, :NonExistentMethod)\
false\
\
julia> a = 1//2;\
\
julia> isdefined(a, 2)\
true\
\
julia> isdefined(a, 3)\
false\
\
julia> isdefined(a, :num)\
true\
\
julia> isdefined(a, :numerator)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2860-L2901)\
\
**[`Core.isdefinedglobal`](https://docs.julialang.org/en/v1/base/base/#Core.isdefinedglobal) — Function**\
\
```julia\
isdefinedglobal(m::Module, s::Symbol, [allow_import::Bool=true, [order::Symbol=:unordered]])\
```\
\
Tests whether a global variable `s` is defined in module `m` (in the current world age). A variable is considered defined if and only if a value may be read from this global variable and an access will not throw. This includes both constants and global variables that have a value set.\
\
If `allow_import` is `false`, the global variable must be defined inside `m` and may not be imported from another module.\
\
This function requires Julia 1.12 or later.\
\
See also [`@isdefined`](https://docs.julialang.org/en/v1/base/base/#Base.@isdefined).\
\
**Examples**\
\
```julia-repl\
julia> isdefinedglobal(Base, :sum)\
true\
\
julia> isdefinedglobal(Base, :NonExistentMethod)\
false\
\
julia> isdefinedglobal(Base, :sum, false)\
true\
\
julia> isdefinedglobal(Main, :sum, false)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2905-L2935)\
\
**[`Base.@isdefined`](https://docs.julialang.org/en/v1/base/base/#Base.@isdefined) — Macro**\
\
```julia\
@isdefined(s)::Bool\
```\
\
Tests whether variable `s` is defined in the current scope.\
\
See also [`isdefined`](https://docs.julialang.org/en/v1/base/base/#Core.isdefined) for field properties and [`isassigned`](https://docs.julialang.org/en/v1/base/arrays/#Base.isassigned) for array indexes or [`haskey`](https://docs.julialang.org/en/v1/base/collections/#Base.haskey) for other mappings.\
\
**Examples**\
\
```julia-repl\
julia> @isdefined newvar\
false\
\
julia> newvar = 1\
1\
\
julia> @isdefined newvar\
true\
\
julia> function f()\
           println(@isdefined x)\
           x = 3\
           println(@isdefined x)\
       end\
f (generic function with 1 method)\
\
julia> f()\
false\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L151-L181)\
\
**[`Base.convert`](https://docs.julialang.org/en/v1/base/base/#Base.convert) — Function**\
\
```julia\
convert(T, x)\
```\
\
Convert `x` to a value of type `T`.\
\
If `T` is an [`Integer`](https://docs.julialang.org/en/v1/base/numbers/#Core.Integer) type, an [`InexactError`](https://docs.julialang.org/en/v1/base/base/#Core.InexactError) will be raised if `x` is not representable by `T`, for example if `x` is not integer-valued, or is outside the range supported by `T`.\
\
**Examples**\
\
```julia-repl\
julia> convert(Int, 3.0)\
3\
\
julia> convert(Int, 3.5)\
ERROR: InexactError: Int64(3.5)\
Stacktrace:\
[...]\
```\
\
If `T` is an [`AbstractFloat`](https://docs.julialang.org/en/v1/base/numbers/#Core.AbstractFloat) type, then it will return the closest value to `x` representable by `T`. Inf is treated as one ulp greater than `floatmax(T)` for purposes of determining nearest.\
\
```julia-repl\
julia> x = 1/3\
0.3333333333333333\
\
julia> convert(Float32, x)\
0.33333334f0\
\
julia> convert(BigFloat, x)\
0.333333333333333314829616256247390992939472198486328125\
```\
\
If `T` is a collection type and `x` a collection, the result of `convert(T, x)` may share memory with all or part of `x`.\
\
```julia-repl\
julia> x = Int[1, 2, 3];\
\
julia> y = convert(Vector{Int}, x);\
\
julia> y === x\
true\
```\
\
See also: [`round`](https://docs.julialang.org/en/v1/base/math/#Base.round), [`trunc`](https://docs.julialang.org/en/v1/base/math/#Base.trunc), [`oftype`](https://docs.julialang.org/en/v1/base/base/#Base.oftype), [`reinterpret`](https://docs.julialang.org/en/v1/base/arrays/#Base.reinterpret).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L421-L468)\
\
**[`Base.promote`](https://docs.julialang.org/en/v1/base/base/#Base.promote) — Function**\
\
```julia\
promote(xs...)\
```\
\
Convert all arguments to a common type, and return them all (as a tuple). If no arguments can be converted, an error is raised.\
\
See also: [`promote_type`](https://docs.julialang.org/en/v1/base/base/#Base.promote_type), [`promote_rule`](https://docs.julialang.org/en/v1/base/base/#Base.promote_rule).\
\
**Examples**\
\
```julia-repl\
julia> promote(Int8(1), Float16(4.5), Float32(4.1))\
(1.0f0, 4.5f0, 4.1f0)\
\
julia> promote_type(Int8, Float16, Float32)\
Float32\
\
julia> reduce(Base.promote_typejoin, (Int8, Float16, Float32))\
Real\
\
julia> promote(1, "x")\
ERROR: promotion of types Int64 and String failed to change any arguments\
[...]\
\
julia> promote_type(Int, String)\
Any\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/promotion.jl#L347-L373)\
\
**[`Base.oftype`](https://docs.julialang.org/en/v1/base/base/#Base.oftype) — Function**\
\
```julia\
oftype(x, y)\
```\
\
Convert `y` to the type of `x` i.e. `convert(typeof(x), y)`.\
\
**Examples**\
\
```julia-repl\
julia> x = 4;\
\
julia> y = 3.;\
\
julia> oftype(x, y)\
3\
\
julia> oftype(y, x)\
4.0\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L698-L715)\
\
**[`Base.widen`](https://docs.julialang.org/en/v1/base/base/#Base.widen) — Function**\
\
```julia\
widen(x)\
```\
\
If `x` is a type, return a "larger" type, defined so that arithmetic operations `+` and `-` are guaranteed not to overflow nor lose precision for any combination of values that type `x` can hold.\
\
For fixed-size integer types less than 128 bits, `widen` will return a type with twice the number of bits.\
\
If `x` is a value, it is converted to `widen(typeof(x))`.\
\
**Examples**\
\
```julia-repl\
julia> widen(Int32)\
Int64\
\
julia> widen(1.5f0)\
1.5\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L936-L956)\
\
**[`Base.identity`](https://docs.julialang.org/en/v1/base/base/#Base.identity) — Function**\
\
```julia\
identity(x)\
```\
\
The identity function. Returns its argument.\
\
See also: [`one`](https://docs.julialang.org/en/v1/base/numbers/#Base.one), [`oneunit`](https://docs.julialang.org/en/v1/base/numbers/#Base.oneunit), and [`LinearAlgebra`](https://docs.julialang.org/en/v1/stdlib/LinearAlgebra/#man-linalg)'s `I`.\
\
**Examples**\
\
```julia-repl\
julia> identity("Well, what did you expect?")\
"Well, what did you expect?"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L574-L586)\
\
**[`Core.WeakRef`](https://docs.julialang.org/en/v1/base/base/#Core.WeakRef) — Type**\
\
```julia\
WeakRef(x)\
```\
\
`w = WeakRef(x)` constructs a [weak reference](https://en.wikipedia.org/wiki/Weak_reference) to the Julia value `x`: although `w` contains a reference to `x`, it does not prevent `x` from being garbage collected. `w.value` is either `x` (if `x` has not been garbage-collected yet) or `nothing` (if `x` has been garbage-collected).\
\
```julia-repl\
julia> x = "a string"\
"a string"\
\
julia> w = WeakRef(x)\
WeakRef("a string")\
\
julia> GC.gc()\
\
julia> w           # a reference is maintained via `x`\
WeakRef("a string")\
\
julia> x = nothing # clear reference\
\
julia> GC.gc()\
\
julia> w\
WeakRef(nothing)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L4-L31)\
\
## [Properties of Types](https://docs.julialang.org/en/v1/base/base/#Properties-of-Types)\
\
### [Type relations](https://docs.julialang.org/en/v1/base/base/#Type-relations)\
\
**[`Base.supertype`](https://docs.julialang.org/en/v1/base/base/#Base.supertype) — Function**\
\
```julia\
supertype(T::Union{DataType, UnionAll})\
```\
\
Return the direct supertype of type `T`. `T` can be a [`DataType`](https://docs.julialang.org/en/v1/base/base/#Core.DataType) or a [`UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll) type. Does not support type [`Union`](https://docs.julialang.org/en/v1/base/base/#Core.Union)s. Also see info on [Types](https://docs.julialang.org/en/v1/manual/types/#man-types).\
\
**Examples**\
\
```julia-repl\
julia> supertype(Int32)\
Signed\
\
julia> supertype(Vector)\
DenseVector (alias for DenseArray{T, 1} where T)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L70-L85)\
\
**[`Core.Type`](https://docs.julialang.org/en/v1/base/base/#Core.Type) — Type**\
\
```julia\
Core.Type{T}\
```\
\
`Core.Type` is an abstract type which has all type objects as its instances. The only instance of the singleton type `Core.Type{T}` is the object `T`.\
\
**Examples**\
\
```julia-repl\
julia> isa(Type{Float64}, Type)\
true\
\
julia> isa(Float64, Type)\
true\
\
julia> isa(Real, Type{Float64})\
false\
\
julia> isa(Real, Type{Real})\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1663-L1684)\
\
**[`Core.DataType`](https://docs.julialang.org/en/v1/base/base/#Core.DataType) — Type**\
\
```julia\
DataType <: Type{T}\
```\
\
`DataType` represents explicitly declared types that have names, explicitly declared supertypes, and, optionally, parameters. Every concrete value in the system is an instance of some `DataType`.\
\
**Examples**\
\
```julia-repl\
julia> typeof(Real)\
DataType\
\
julia> typeof(Int)\
DataType\
\
julia> struct Point\
           x::Int\
           y\
       end\
\
julia> typeof(Point)\
DataType\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1687-L1710)\
\
**[`Core.:<:`](https://docs.julialang.org/en/v1/base/base/#Core.:%3C:) — Function**\
\
```julia\
<:(T1, T2)::Bool\
```\
\
Subtyping relation, defined between two types. In Julia, a type `S` is said to be a *subtype* of a type `T` if and only if we have `S <: T`.\
\
For any type `L` and any type `R`, `L <: R` implies that any value `v` of type `L` is also of type `R`. I.e., `(L <: R) && (v isa L)` implies `v isa R`.\
\
The subtyping relation is a *partial order*. I.e., `<:` is:\
\
- *reflexive*: for any type `T`, `T <: T` holds\
- *antisymmetric*: for any type `A` and any type `B`, `(A <: B) && (B <: A)` implies `A == B`\
- *transitive*: for any type `A`, any type `B` and any type `C`; `(A <: B) && (B <: C)` implies `A <: C`\
\
See also info on [Types](https://docs.julialang.org/en/v1/manual/types/#man-types), [`Union{}`](https://docs.julialang.org/en/v1/base/base/#Union{}), [`Any`](https://docs.julialang.org/en/v1/base/base/#Core.Any), [`isa`](https://docs.julialang.org/en/v1/base/base/#Core.isa).\
\
**Examples**\
\
```julia-repl\
julia> Float64 <: AbstractFloat\
true\
\
julia> Vector{Int} <: AbstractArray\
true\
\
julia> Matrix{Float64} <: Matrix{AbstractFloat}  # `Matrix` is invariant\
false\
\
julia> Tuple{Float64} <: Tuple{AbstractFloat}    # `Tuple` is covariant\
true\
\
julia> Union{} <: Int  # The bottom type, `Union{}`, subtypes each type.\
true\
\
julia> Union{} <: Float32 <: AbstractFloat <: Real <: Number <: Any  # Operator chaining\
true\
```\
\
The `<:` keyword also has several syntactic uses which represent the same subtyping relation, but which do not execute the operator or return a Bool:\
\
- To specify the lower bound and the upper bound on a parameter of a [`UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll) type in a [`where`](https://docs.julialang.org/en/v1/base/base/#where) statement.\
- To specify the lower bound and the upper bound on a (static) parameter of a method, see [Parametric Methods](https://docs.julialang.org/en/v1/manual/methods/#Parametric-Methods).\
- To define a subtyping relation while declaring a new type, see [`struct`](https://docs.julialang.org/en/v1/base/base/#struct) and [`abstract type`](https://docs.julialang.org/en/v1/base/base/#abstract%20type).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L5-L58)\
\
**[`Core.:>:`](https://docs.julialang.org/en/v1/base/base/#Core.:%3E:) — Function**\
\
```julia\
>:(T1, T2)\
```\
\
Supertype operator, equivalent to `T2 <: T1`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L63-L67)\
\
**[`Base.typejoin`](https://docs.julialang.org/en/v1/base/base/#Base.typejoin) — Function**\
\
```julia\
typejoin(T, S, ...)\
```\
\
Return the closest common ancestor of types `T` and `S`, i.e. the narrowest type from which they both inherit. Recurses on additional varargs.\
\
**Examples**\
\
```julia-repl\
julia> typejoin(Int, Float64)\
Real\
\
julia> typejoin(Int, Float64, ComplexF32)\
Number\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/promotion.jl#L5-L19)\
\
**[`Base.typeintersect`](https://docs.julialang.org/en/v1/base/base/#Base.typeintersect) — Function**\
\
```julia\
typeintersect(T::Type, S::Type)\
```\
\
Compute a type that contains the intersection of `T` and `S`. Usually this will be the smallest such type or one close to it.\
\
A special case where exact behavior is guaranteed: when `T <: S`, `typeintersect(S, T) == T == typeintersect(T, S)`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1138-L1146)\
\
**[`Base.promote_type`](https://docs.julialang.org/en/v1/base/base/#Base.promote_type) — Function**\
\
```julia\
promote_type(type1, type2, ...)\
```\
\
Promotion refers to converting values of mixed types to a single common type. `promote_type` represents the default promotion behavior in Julia when operators (usually mathematical) are given arguments of differing types. `promote_type` generally tries to return a type which can at least approximate most values of either input type without excessively widening. Some loss is tolerated; for example, `promote_type(Int64, Float64)` returns [`Float64`](https://docs.julialang.org/en/v1/base/numbers/#Core.Float64) even though strictly, not all [`Int64`](https://docs.julialang.org/en/v1/base/numbers/#Core.Int64) values can be represented exactly as `Float64` values.\
\
See also: [`promote`](https://docs.julialang.org/en/v1/base/base/#Base.promote), [`promote_typejoin`](https://docs.julialang.org/en/v1/base/base/#Base.promote_typejoin), [`promote_rule`](https://docs.julialang.org/en/v1/base/base/#Base.promote_rule).\
\
**Examples**\
\
```julia-repl\
julia> promote_type(Int64, Float64)\
Float64\
\
julia> promote_type(Int32, Int64)\
Int64\
\
julia> promote_type(Float32, BigInt)\
BigFloat\
\
julia> promote_type(Int16, Float16)\
Float16\
\
julia> promote_type(Int64, Float16)\
Float16\
\
julia> promote_type(Int8, UInt16)\
UInt16\
```\
\
To overload promotion for your own types you should overload [`promote_rule`](https://docs.julialang.org/en/v1/base/base/#Base.promote_rule). `promote_type` calls `promote_rule` internally to determine the type. Overloading `promote_type` directly can cause ambiguity errors.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/promotion.jl#L263-L302)\
\
**[`Base.promote_rule`](https://docs.julialang.org/en/v1/base/base/#Base.promote_rule) — Function**\
\
```julia\
promote_rule(type1, type2)\
```\
\
Specifies what type should be used by [`promote`](https://docs.julialang.org/en/v1/base/base/#Base.promote) when given values of types `type1` and `type2`. This function should not be called directly, but should have definitions added to it for new types as appropriate.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/promotion.jl#L325-L331)\
\
**[`Base.promote_typejoin`](https://docs.julialang.org/en/v1/base/base/#Base.promote_typejoin) — Function**\
\
```julia\
promote_typejoin(T, S)\
```\
\
Compute a type that contains both `T` and `S`, which could be either a parent of both types, or a `Union` if appropriate. Falls back to [`typejoin`](https://docs.julialang.org/en/v1/base/base/#Base.typejoin).\
\
See instead [`promote`](https://docs.julialang.org/en/v1/base/base/#Base.promote), [`promote_type`](https://docs.julialang.org/en/v1/base/base/#Base.promote_type).\
\
**Examples**\
\
```julia-repl\
julia> Base.promote_typejoin(Int, Float64)\
Real\
\
julia> Base.promote_type(Int, Float64)\
Float64\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/promotion.jl#L161-L178)\
\
**[`Base.iskindtype`](https://docs.julialang.org/en/v1/base/base/#Base.iskindtype) — Function**\
\
```julia\
Base.iskindtype(T)\
```\
\
Determine whether `T` is a kind, that is, the type of a Julia type: a [`DataType`](https://docs.julialang.org/en/v1/base/base/#Core.DataType), [`Union`](https://docs.julialang.org/en/v1/base/base/#Core.Union), [`UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll), or [`Core.TypeofBottom`](https://docs.julialang.org/en/v1/base/base/#Core.TypeofBottom).\
\
All kinds are [concrete](https://docs.julialang.org/en/v1/base/base/#Base.isconcretetype) because types are Julia values.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L991-L999)\
\
**[`Base.isdispatchtuple`](https://docs.julialang.org/en/v1/base/base/#Base.isdispatchtuple) — Function**\
\
```julia\
isdispatchtuple(T)\
```\
\
Determine whether type `T` is a [`Tuple`](https://docs.julialang.org/en/v1/base/base/#Core.Tuple) that could appear as a type signature in dispatch. For this to be true, every element of the tuple type must be either:\
\
- [concrete](https://docs.julialang.org/en/v1/base/base/#Base.isconcretetype) but not a [kind type](https://docs.julialang.org/en/v1/base/base/#Base.iskindtype)\
- a [`Type{U}`](https://docs.julialang.org/en/v1/base/base/#Core.Type) with no free type variables in `U`\
\
A dispatch tuple is relevant for method dispatch because it has no inhabited subtypes.\
\
For example, `Tuple{Int, DataType}` is concrete, but is not a dispatch tuple because `Tuple{Int, Type{Bool}}` is an inhabited subtype.\
\
`Tuple{Tuple{DataType}}` *is* a dispatch tuple because `Tuple{DataType}` is concrete and not a kind; the subtype `Tuple{Tuple{Type{Int}}}` is not inhabited.\
\
If `T` is not a type, then return `false`.\
\
**Examples**\
\
```julia-repl\
julia> isdispatchtuple(Int)\
false\
\
julia> isdispatchtuple(Tuple{Int})\
true\
\
julia> isdispatchtuple(Tuple{Number})\
false\
\
julia> isdispatchtuple(Tuple{DataType})\
false\
\
julia> isdispatchtuple(Tuple{Type{Int}})\
true\
\
julia> isdispatchtuple(Tuple{Type})\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L904-L946)\
\
### [Declared structure](https://docs.julialang.org/en/v1/base/base/#Declared-structure)\
\
**[`Base.ismutable`](https://docs.julialang.org/en/v1/base/base/#Base.ismutable) — Function**\
\
```julia\
ismutable(v)::Bool\
```\
\
Return `true` if and only if value `v` is mutable. See [Mutable Composite Types](https://docs.julialang.org/en/v1/manual/types/#Mutable-Composite-Types) for a discussion of immutability. Note that this function works on values, so if you give it a `DataType`, it will tell you that a value of the type is mutable.\
\
For technical reasons, `ismutable` returns `true` for values of certain special types (for example `String` and `Symbol`) even though they cannot be mutated in a permissible way.\
\
See also [`isbits`](https://docs.julialang.org/en/v1/base/base/#Base.isbits), [`isstructtype`](https://docs.julialang.org/en/v1/base/base/#Base.isstructtype).\
\
**Examples**\
\
```julia-repl\
julia> ismutable(1)\
false\
\
julia> ismutable([1,2])\
true\
```\
\
This function requires at least Julia 1.5.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L778-L802)\
\
**[`Base.isimmutable`](https://docs.julialang.org/en/v1/base/base/#Base.isimmutable) — Function**\
\
```julia\
isimmutable(v) -> Bool\
```\
\
Consider using `!ismutable(v)` instead, as `isimmutable(v)` will be replaced by `!ismutable(v)` in a future release. (Since Julia 1.5)\
\
Return `true` iff value `v` is immutable. See [Mutable Composite Types](https://docs.julialang.org/en/v1/manual/types/#Mutable-Composite-Types) for a discussion of immutability. Note that this function works on values, so if you give it a type, it will tell you that a value of `DataType` is mutable.\
\
**Examples**\
\
```julia-repl\
julia> isimmutable(1)\
true\
\
julia> isimmutable([1,2])\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/deprecated.jl#L367-L383)\
\
**[`Base.ismutabletype`](https://docs.julialang.org/en/v1/base/base/#Base.ismutabletype) — Function**\
\
```julia\
ismutabletype(T)::Bool\
```\
\
Determine whether type `T` was declared as a mutable type (i.e. using `mutable struct` keyword). If `T` is not a type, then return `false`.\
\
This function requires at least Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L807-L816)\
\
**[`Base.isabstracttype`](https://docs.julialang.org/en/v1/base/base/#Base.isabstracttype) — Function**\
\
```julia\
isabstracttype(T)\
```\
\
Determine whether type `T` was declared as an abstract type (i.e. using the `abstract type` syntax). If `T` is not a type, then return `false`.\
\
While abstract types are not [concrete](https://docs.julialang.org/en/v1/base/base/#Base.isconcretetype) and vice versa, types can be neither concrete nor abstract (for example, `Vector` (a [`UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll))).\
\
See also: [`isconcretetype`](https://docs.julialang.org/en/v1/base/base/#Base.isconcretetype).\
\
**Examples**\
\
```julia-repl\
julia> isabstracttype(AbstractArray)\
true\
\
julia> isabstracttype(Vector)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1088-L1110)\
\
**[`Base.isprimitivetype`](https://docs.julialang.org/en/v1/base/base/#Base.isprimitivetype) — Function**\
\
```julia\
isprimitivetype(T)::Bool\
```\
\
Determine whether type `T` was declared as a primitive type (i.e. using the `primitive type` syntax). If `T` is not a type, then return `false`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L841-L847)\
\
**[`Base.issingletontype`](https://docs.julialang.org/en/v1/base/base/#Base.issingletontype) — Function**\
\
```julia\
Base.issingletontype(T)\
```\
\
Determine whether type `T` has exactly one possible instance; for example, a struct type with no fields except other singleton values. If `T` is not a concrete type, then return `false`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1129-L1135)\
\
**[`Base.isstructtype`](https://docs.julialang.org/en/v1/base/base/#Base.isstructtype) — Function**\
\
```julia\
isstructtype(T)::Bool\
```\
\
Determine whether type `T` was declared as a struct type (i.e. using the `struct` or `mutable struct` keyword). If `T` is not a type, then return `false`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L826-L832)\
\
**[`Base.nameof`](https://docs.julialang.org/en/v1/base/base/#Base.nameof-Tuple{DataType}) — Method**\
\
```julia\
nameof(t::DataType)::Symbol\
```\
\
Get the name of a (potentially `UnionAll`-wrapped) `DataType` (without its parent module) as a symbol.\
\
**Examples**\
\
```julia-repl\
julia> module Foo\
           struct S{T}\
           end\
       end\
Foo\
\
julia> nameof(Foo.S{T} where T)\
:S\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L413-L430)\
\
**[`Base.fieldnames`](https://docs.julialang.org/en/v1/base/base/#Base.fieldnames) — Function**\
\
```julia\
fieldnames(x::DataType)\
```\
\
Get a tuple with the names of the fields of a `DataType`.\
\
Each name is a `Symbol`, except when `x <: Tuple`, in which case each name (actually the index of the field) is an `Int`.\
\
See also [`propertynames`](https://docs.julialang.org/en/v1/base/base/#Base.propertynames), [`hasfield`](https://docs.julialang.org/en/v1/base/base/#Base.hasfield).\
\
**Examples**\
\
```julia-repl\
julia> fieldnames(Rational)\
(:num, :den)\
\
julia> fieldnames(typeof(1+im))\
(:re, :im)\
\
julia> fieldnames(Tuple{String,Int})\
(1, 2)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L359-L380)\
\
**[`Base.fieldname`](https://docs.julialang.org/en/v1/base/base/#Base.fieldname) — Function**\
\
```julia\
fieldname(x::DataType, i::Integer)\
```\
\
Get the name of field `i` of a `DataType`.\
\
The return type is `Symbol`, except when `x <: Tuple`, in which case the index of the field is returned, of type `Int`.\
\
**Examples**\
\
```julia-repl\
julia> fieldname(Rational, 1)\
:num\
\
julia> fieldname(Rational, 2)\
:den\
\
julia> fieldname(Tuple{String,Int}, 2)\
2\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L320-L338)\
\
**[`Base.fieldindex`](https://docs.julialang.org/en/v1/base/base/#Base.fieldindex) — Function**\
\
```julia\
fieldindex(T, name::Symbol, err:Bool=true)\
```\
\
Get the index of a named field, throwing an error if the field does not exist (when err==true) or returning 0 (when err==false).\
\
**Examples**\
\
```julia-repl\
julia> struct Foo\
           x::Int64\
           y::String\
       end\
\
julia> fieldindex(Foo, :y)\
2\
\
julia> fieldindex(Foo, :z)\
ERROR: FieldError: type Foo has no field `z`, available fields: `x`, `y`\
Stacktrace:\
[...]\
\
julia> fieldindex(Foo, :z, false)\
0\
```\
\
This function is exported as of Julia 1.13.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1221-L1248)\
\
**[`Core.fieldtype`](https://docs.julialang.org/en/v1/base/base/#Core.fieldtype) — Function**\
\
```julia\
fieldtype(T, name::Symbol | index::Int)\
```\
\
Determine the declared type of a field (specified by name or index) in a composite DataType `T`.\
\
**Examples**\
\
```julia-repl\
julia> struct Foo\
           x::Int64\
           y::String\
       end\
\
julia> fieldtype(Foo, :x)\
Int64\
\
julia> fieldtype(Foo, 2)\
String\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1200-L1218)\
\
**[`Base.fieldtypes`](https://docs.julialang.org/en/v1/base/base/#Base.fieldtypes) — Function**\
\
```julia\
fieldtypes(T::Type)\
```\
\
The declared types of all fields in a composite DataType `T` as a tuple.\
\
This function requires at least Julia 1.1.\
\
**Examples**\
\
```julia-repl\
julia> struct Foo\
           x::Int64\
           y::String\
       end\
\
julia> fieldtypes(Foo)\
(Int64, String)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1354-L1372)\
\
**[`Base.fieldcount`](https://docs.julialang.org/en/v1/base/base/#Base.fieldcount) — Function**\
\
```julia\
fieldcount(t::Type)\
```\
\
Get the number of fields that an instance of the given type would have. An error is thrown if the type is too abstract to determine this.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1302-L1307)\
\
**[`Base.hasfield`](https://docs.julialang.org/en/v1/base/base/#Base.hasfield) — Function**\
\
```julia\
hasfield(T::Type, name::Symbol)\
```\
\
Return a boolean indicating whether `T` has `name` as one of its own fields.\
\
See also [`fieldnames`](https://docs.julialang.org/en/v1/base/base/#Base.fieldnames), [`fieldcount`](https://docs.julialang.org/en/v1/base/base/#Base.fieldcount), [`hasproperty`](https://docs.julialang.org/en/v1/base/base/#Base.hasproperty).\
\
This function requires at least Julia 1.2.\
\
**Examples**\
\
```julia-repl\
julia> struct Foo\
            bar::Int\
       end\
\
julia> hasfield(Foo, :bar)\
true\
\
julia> hasfield(Foo, :x)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L388-L410)\
\
**[`Core.nfields`](https://docs.julialang.org/en/v1/base/base/#Core.nfields) — Function**\
\
```julia\
nfields(x)::Int\
```\
\
Get the number of fields in the given object.\
\
**Examples**\
\
```julia-repl\
julia> a = 1//2;\
\
julia> nfields(a)\
2\
\
julia> b = 1\
1\
\
julia> nfields(b)\
0\
\
julia> ex = ErrorException("I've done a bad thing");\
\
julia> nfields(ex)\
1\
```\
\
In these examples, `a` is a [`Rational`](https://docs.julialang.org/en/v1/base/numbers/#Base.Rational), which has two fields. `b` is an `Int`, which is a primitive bitstype with no fields at all. `ex` is an [`ErrorException`](https://docs.julialang.org/en/v1/base/base/#Core.ErrorException), which has one field.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1954-L1981)\
\
**[`Base.isconst`](https://docs.julialang.org/en/v1/base/base/#Base.isconst) — Function**\
\
```julia\
isconst(t::DataType, s::Union{Int,Symbol})::Bool\
```\
\
Determine whether a field `s` is const in a given type `t` in the sense that a read from said field is consistent for egal objects. Note in particular that out-of-bounds fields are considered const under this definition (because they always throw).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L473-L481)\
\
```julia\
isconst(m::Module, s::Symbol)::Bool\
isconst(g::GlobalRef)::Bool\
```\
\
Determine whether a global is `const` in a given module `m`, either because it was declared constant or because it was imported from a constant binding. Note that constant-ness is specific to a particular world age, so the result of this function may not be assumed to hold after a world age update.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L456-L465)\
\
**[`Base.isfieldatomic`](https://docs.julialang.org/en/v1/base/base/#Base.isfieldatomic) — Function**\
\
```julia\
isfieldatomic(t::DataType, s::Union{Int,Symbol})::Bool\
```\
\
Determine whether a field `s` is declared `@atomic` in a given type `t`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L501-L505)\
\
### [Memory layout](https://docs.julialang.org/en/v1/base/base/#Memory-layout)\
\
**[`Base.sizeof`](https://docs.julialang.org/en/v1/base/base/#Base.sizeof-Tuple{Type}) — Method**\
\
```julia\
sizeof(T::DataType)\
sizeof(obj)\
```\
\
Size, in bytes, of the canonical binary representation of the given `DataType` `T`, if any. Or the size, in bytes, of object `obj` if it is not a `DataType`.\
\
See also [`Base.summarysize`](https://docs.julialang.org/en/v1/base/base/#Base.summarysize).\
\
**Examples**\
\
```julia-repl\
julia> sizeof(Float32)\
4\
\
julia> sizeof(ComplexF64)\
16\
\
julia> sizeof(1.0)\
8\
\
julia> sizeof(collect(1.0:10.0))\
80\
\
julia> struct StructWithPadding\
           x::Int64\
           flag::Bool\
       end\
\
julia> sizeof(StructWithPadding) # not the sum of `sizeof` of fields due to padding\
16\
\
julia> sizeof(Int64) + sizeof(Bool) # different from above\
9\
```\
\
If `DataType` `T` does not have a specific size, an error is thrown.\
\
```julia-repl\
julia> sizeof(AbstractArray)\
ERROR: Abstract type AbstractArray does not have a definite size.\
Stacktrace:\
[...]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L794-L837)\
\
**[`Base.isconcretetype`](https://docs.julialang.org/en/v1/base/base/#Base.isconcretetype) — Function**\
\
```julia\
isconcretetype(T)\
```\
\
Determine whether type `T` is a concrete type, meaning it could have direct instances (values `x` such that `typeof(x) === T`). Note that this is not the negation of `isabstracttype(T)`. If `T` is not a type, then return `false`.\
\
While concrete types are not [abstract](https://docs.julialang.org/en/v1/base/base/#Base.isabstracttype) and vice versa, types can be neither concrete nor abstract (for example, `Vector` (a [`UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll))).\
\
`T` must be the exact type that would be returned from `typeof`. It is possible for a type `U` to exist such that `T == U`, `isconcretetype(T)`, but `!isconcretetype(U)`.\
\
See also: [`isbits`](https://docs.julialang.org/en/v1/base/base/#Base.isbits), [`isabstracttype`](https://docs.julialang.org/en/v1/base/base/#Base.isabstracttype), [`issingletontype`](https://docs.julialang.org/en/v1/base/base/#Base.issingletontype).\
\
**Examples**\
\
```julia-repl\
julia> isconcretetype(Complex)\
false\
\
julia> isconcretetype(Complex{Float32})\
true\
\
julia> isconcretetype(Vector)\
false\
\
julia> isconcretetype(Vector{Complex})\
true\
\
julia> isconcretetype(Vector{Complex{Float32}})\
true\
\
julia> isconcretetype(Union{})\
false\
\
julia> isconcretetype(Union{Int,String})\
false\
\
julia> isconcretetype(Tuple{T} where T<:Int)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1039-L1085)\
\
**[`Base.isbits`](https://docs.julialang.org/en/v1/base/base/#Base.isbits) — Function**\
\
```julia\
isbits(x)\
```\
\
Return `true` if `x` is an instance of an [`isbitstype`](https://docs.julialang.org/en/v1/base/base/#Base.isbitstype) type.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L882-L886)\
\
**[`Base.isbitstype`](https://docs.julialang.org/en/v1/base/base/#Base.isbitstype) — Function**\
\
```julia\
isbitstype(T)\
```\
\
Return `true` if type `T` is a "plain data" type, meaning it is immutable and contains no references to other values, only `primitive` types and other `isbitstype` types. Typical examples are numeric types such as [`UInt8`](https://docs.julialang.org/en/v1/base/numbers/#Core.UInt8), [`Float64`](https://docs.julialang.org/en/v1/base/numbers/#Core.Float64), and [`Complex{Float64}`](https://docs.julialang.org/en/v1/base/numbers/#Base.Complex). This category of types is significant since they are valid as type parameters, may not track [`isdefined`](https://docs.julialang.org/en/v1/base/base/#Core.isdefined) / [`isassigned`](https://docs.julialang.org/en/v1/base/arrays/#Base.isassigned) status, and have a defined layout that is compatible with C. If `T` is not a type, then return `false`.\
\
See also [`isbits`](https://docs.julialang.org/en/v1/base/base/#Base.isbits), [`isprimitivetype`](https://docs.julialang.org/en/v1/base/base/#Base.isprimitivetype), [`ismutable`](https://docs.julialang.org/en/v1/base/base/#Base.ismutable).\
\
**Examples**\
\
```julia-repl\
julia> isbitstype(Complex{Float64})\
true\
\
julia> isbitstype(Complex)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L856-L879)\
\
**[`Base.fieldoffset`](https://docs.julialang.org/en/v1/base/base/#Base.fieldoffset) — Function**\
\
```julia\
fieldoffset(type, name::Symbol | i::Integer)\
```\
\
The byte offset of a field (specified by name or index) of a type relative to its start.\
\
**Examples**\
\
```julia-repl\
julia> struct Foo\
           x::Int64\
           y::String\
       end\
\
julia> fieldoffset(Foo, 2)\
0x0000000000000008\
\
julia> fieldoffset(Foo, :x)\
0x0000000000000000\
```\
\
We can use it to summarize information about a struct:\
\
```julia-repl\
julia> structinfo(T) = [(fieldoffset(T,i), fieldname(T,i), fieldtype(T,i)) for i = 1:fieldcount(T)];\
\
julia> structinfo(Base.Filesystem.StatStruct)\
14-element Vector{Tuple{UInt64, Symbol, Type}}:\
 (0x0000000000000000, :desc, Union{RawFD, String})\
 (0x0000000000000008, :device, UInt64)\
 (0x0000000000000010, :inode, UInt64)\
 (0x0000000000000018, :mode, UInt64)\
 (0x0000000000000020, :nlink, Int64)\
 (0x0000000000000028, :uid, UInt64)\
 (0x0000000000000030, :gid, UInt64)\
 (0x0000000000000038, :rdev, UInt64)\
 (0x0000000000000040, :size, Int64)\
 (0x0000000000000048, :blksize, Int64)\
 (0x0000000000000050, :blocks, Int64)\
 (0x0000000000000058, :mtime, Float64)\
 (0x0000000000000060, :ctime, Float64)\
 (0x0000000000000068, :ioerrno, Int32)\
```\
\
Specifying the field by name rather than index requires Julia 1.13 or later.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1152-L1196)\
\
**[`Base.datatype_alignment`](https://docs.julialang.org/en/v1/base/base/#Base.datatype_alignment) — Function**\
\
```julia\
Base.datatype_alignment(dt::DataType)::Int\
```\
\
Memory allocation minimum alignment for instances of this type. Can be called on any `isconcretetype`, although for Memory it will give the alignment of the elements, not the whole object.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L585-L591)\
\
**[`Base.datatype_haspadding`](https://docs.julialang.org/en/v1/base/base/#Base.datatype_haspadding) — Function**\
\
```julia\
Base.datatype_haspadding(dt::DataType)::Bool\
```\
\
Return whether the fields of instances of this type are packed in memory, with no intervening padding bits (defined as bits whose value does not impact the semantic value of the instance itself). Can be called on any `isconcretetype`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L629-L636)\
\
**[`Base.datatype_pointerfree`](https://docs.julialang.org/en/v1/base/base/#Base.datatype_pointerfree) — Function**\
\
```julia\
Base.datatype_pointerfree(dt::DataType)::Bool\
```\
\
Return whether instances of this type can contain references to gc-managed memory. Can be called on any `isconcretetype`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L684-L689)\
\
### [Special values](https://docs.julialang.org/en/v1/base/base/#Special-values)\
\
**[`Base.typemin`](https://docs.julialang.org/en/v1/base/base/#Base.typemin) — Function**\
\
```julia\
typemin(T)\
```\
\
The lowest value representable by the given (real) numeric DataType `T`.\
\
See also: [`floatmin`](https://docs.julialang.org/en/v1/base/base/#Base.floatmin), [`maxintfloat`](https://docs.julialang.org/en/v1/base/base/#Base.maxintfloat), [`typemax`](https://docs.julialang.org/en/v1/base/base/#Base.typemax), [`eps`](https://docs.julialang.org/en/v1/base/base/#Base.eps-Tuple{Type{%3C:AbstractFloat}}).\
\
**Examples**\
\
```julia-repl\
julia> typemin(Int8)\
-128\
\
julia> typemin(UInt32)\
0x00000000\
\
julia> typemin(Float16)\
-Inf16\
\
julia> typemin(Float32)\
-Inf32\
\
julia> floatmin(Float32)  # smallest positive finite Float32 floating point number\
1.1754944f-38\
\
julia> nextfloat(-Inf32) == -floatmax(Float32)  # equivalent ways of getting the lowest finite Float32 floating point number\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/int.jl#L797-L824)\
\
**[`Base.typemax`](https://docs.julialang.org/en/v1/base/base/#Base.typemax) — Function**\
\
```julia\
typemax(T)\
```\
\
The highest value representable by the given (real) numeric `DataType`.\
\
See also: [`floatmax`](https://docs.julialang.org/en/v1/base/base/#Base.floatmax), [`maxintfloat`](https://docs.julialang.org/en/v1/base/base/#Base.maxintfloat), [`typemin`](https://docs.julialang.org/en/v1/base/base/#Base.typemin), [`eps`](https://docs.julialang.org/en/v1/base/base/#Base.eps-Tuple{Type{%3C:AbstractFloat}}).\
\
**Examples**\
\
```julia-repl\
julia> typemax(Int8)\
127\
\
julia> typemax(UInt32)\
0xffffffff\
\
julia> typemax(Float64)\
Inf\
\
julia> typemax(Float32)\
Inf32\
\
julia> floatmax(Float32)  # largest positive finite Float32 floating point number\
3.4028235f38\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/int.jl#L827-L851)\
\
**[`Base.floatmin`](https://docs.julialang.org/en/v1/base/base/#Base.floatmin) — Function**\
\
```julia\
floatmin(T = Float64)\
```\
\
Return the smallest positive normal number representable by the floating-point type `T`.\
\
See also: [`typemin`](https://docs.julialang.org/en/v1/base/base/#Base.typemin), [`maxintfloat`](https://docs.julialang.org/en/v1/base/base/#Base.maxintfloat), [`floatmax`](https://docs.julialang.org/en/v1/base/base/#Base.floatmax), [`eps`](https://docs.julialang.org/en/v1/base/base/#Base.eps-Tuple{Type{%3C:AbstractFloat}}).\
\
**Examples**\
\
```julia-repl\
julia> floatmin(Float16)\
Float16(6.104e-5)\
\
julia> floatmin(Float32)\
1.1754944f-38\
\
julia> floatmin()\
2.2250738585072014e-308\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/float.jl#L997-L1016)\
\
**[`Base.floatmax`](https://docs.julialang.org/en/v1/base/base/#Base.floatmax) — Function**\
\
```julia\
floatmax(T = Float64)\
```\
\
Return the largest finite number representable by the floating-point type `T`.\
\
See also: [`typemax`](https://docs.julialang.org/en/v1/base/base/#Base.typemax), [`maxintfloat`](https://docs.julialang.org/en/v1/base/base/#Base.maxintfloat), [`floatmin`](https://docs.julialang.org/en/v1/base/base/#Base.floatmin), [`eps`](https://docs.julialang.org/en/v1/base/base/#Base.eps-Tuple{Type{%3C:AbstractFloat}}).\
\
**Examples**\
\
```julia-repl\
julia> floatmax(Float16)\
Float16(6.55e4)\
\
julia> floatmax(Float32)\
3.4028235f38\
\
julia> floatmax()\
1.7976931348623157e308\
\
julia> typemax(Float64)\
Inf\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/float.jl#L1019-L1040)\
\
**[`Base.maxintfloat`](https://docs.julialang.org/en/v1/base/base/#Base.maxintfloat) — Function**\
\
```julia\
maxintfloat(T, S)\
```\
\
The largest consecutive integer representable in the given floating-point type `T` that also does not exceed the maximum integer representable by the integer type `S`. Equivalently, it is the minimum of `maxintfloat(T)` and [`typemax(S)`](https://docs.julialang.org/en/v1/base/base/#Base.typemax).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/floatfuncs.jl#L37-L43)\
\
```julia\
maxintfloat(T=Float64)\
```\
\
The largest consecutive integer-valued floating-point number that is exactly represented in the given floating-point type `T` (which defaults to `Float64`).\
\
That is, `maxintfloat` returns the smallest positive integer-valued floating-point number `n` such that `n+1` is *not* exactly representable in the type `T`.\
\
When an `Integer`-type value is needed, use `Integer(maxintfloat(T))`.\
\
See also: [`typemax`](https://docs.julialang.org/en/v1/base/base/#Base.typemax), [`floatmax`](https://docs.julialang.org/en/v1/base/base/#Base.floatmax).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/floatfuncs.jl#L19-L31)\
\
**[`Base.eps`](https://docs.julialang.org/en/v1/base/base/#Base.eps-Tuple{Type{%3C:AbstractFloat}}) — Method**\
\
```julia\
eps(::Type{T}) where T<:AbstractFloat\
eps()\
```\
\
Return the *machine epsilon* of the floating point type `T` (`T = Float64` by default). This is defined as the gap between 1 and the next largest value representable by `typeof(one(T))`, and is equivalent to `eps(one(T))`. (Since `eps(T)` is a bound on the *relative error* of `T`, it is a "dimensionless" quantity like [`one`](https://docs.julialang.org/en/v1/base/numbers/#Base.one).)\
\
**Examples**\
\
```julia-repl\
julia> eps()\
2.220446049250313e-16\
\
julia> eps(Float32)\
1.1920929f-7\
\
julia> 1.0 + eps()\
1.0000000000000002\
\
julia> 1.0 + eps()/2\
1.0\
```\
\
More generally, for any floating-point numeric type, `eps` corresponds to an upper bound on the distance to the nearest floating-point complex value: if $\text{fl}(x)$ is the closest floating-point value to a number $x$ (e.g. an arbitrary real number), then $\text{fl}(x)$ satisfies $|x - \text{fl}(x)| ≤ \text{eps}(x)/2$, not including overflow cases. This allows the definition of `eps` to be extended to complex numbers, for which $\text{fl}(a + ib) = \text{fl}(a) + i \text{fl}(b)$.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/float.jl#L1046-L1076)\
\
**[`Base.eps`](https://docs.julialang.org/en/v1/base/base/#Base.eps-Tuple{AbstractFloat}) — Method**\
\
```julia\
eps(x::AbstractFloat)\
```\
\
Return the *unit in last place* (ulp) of `x`. This is the distance between consecutive representable floating point values at `x`. In most cases, if the distance on either side of `x` is different, then the larger of the two is taken, that is\
\
```julia\
eps(x) == max(x-prevfloat(x), nextfloat(x)-x)\
```\
\
The exceptions to this rule are the smallest and largest finite values (e.g. `nextfloat(-Inf)` and `prevfloat(Inf)` for [`Float64`](https://docs.julialang.org/en/v1/base/numbers/#Core.Float64)), which round to the smaller of the values.\
\
The rationale for this behavior is that `eps` bounds the floating point rounding error. Under the default `RoundNearest` rounding mode, if $y$ is a real number and $x$ is the nearest floating point number to $y$, then\
\
\[|y-x| \leq \operatorname{eps}(x)/2.\]\
\
See also: [`nextfloat`](https://docs.julialang.org/en/v1/base/numbers/#Base.nextfloat), [`issubnormal`](https://docs.julialang.org/en/v1/base/numbers/#Base.issubnormal), [`floatmax`](https://docs.julialang.org/en/v1/base/base/#Base.floatmax).\
\
**Examples**\
\
```julia-repl\
julia> eps(1.0)\
2.220446049250313e-16\
\
julia> eps(prevfloat(2.0))\
2.220446049250313e-16\
\
julia> eps(2.0)\
4.440892098500626e-16\
\
julia> x = prevfloat(Inf)      # largest finite Float64\
1.7976931348623157e308\
\
julia> x + eps(x)/2            # rounds up\
Inf\
\
julia> x + prevfloat(eps(x)/2) # rounds down\
1.7976931348623157e308\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/float.jl#L1079-L1122)\
\
**[`Base.instances`](https://docs.julialang.org/en/v1/base/base/#Base.instances) — Function**\
\
```julia\
instances(T::Type)\
```\
\
Return a collection of all instances of the given type, if applicable. Mostly used for enumerated types (see `@enum`).\
\
**Examples**\
\
```julia-repl\
julia> @enum Color red blue green\
\
julia> instances(Color)\
(red, blue, green)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L1377-L1390)\
\
## [Special Types](https://docs.julialang.org/en/v1/base/base/#Special-Types)\
\
**[`Core.Any`](https://docs.julialang.org/en/v1/base/base/#Core.Any) — Type**\
\
```julia\
Any::DataType\
```\
\
`Any` is the union of all types. It has the defining property `isa(x, Any) == true` for any `x`. `Any` therefore describes the entire universe of possible values. For example `Integer` is a subset of `Any` that includes `Int`, `Int8`, and other integer types.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3392-L3398)\
\
**[`Core.Union`](https://docs.julialang.org/en/v1/base/base/#Core.Union) — Type**\
\
```julia\
Union{Types...}\
```\
\
A `Union` type is an abstract type which includes all instances of any of its argument types. This means that `T <: Union{T,S}` and `S <: Union{T,S}`.\
\
Like other abstract types, it cannot be instantiated, even if all of its arguments are non abstract.\
\
**Examples**\
\
```julia-repl\
julia> IntOrString = Union{Int,AbstractString}\
Union{Int64, AbstractString}\
\
julia> 1 isa IntOrString # instance of Int is included in the union\
true\
\
julia> "Hello!" isa IntOrString # String is also included\
true\
\
julia> 1.0 isa IntOrString # Float64 is not included because it is neither Int nor AbstractString\
false\
```\
\
**Extended Help**\
\
Unlike most other parametric types, unions are covariant in their parameters. For example, `Union{Real, String}` is a subtype of `Union{Number, AbstractString}`.\
\
The empty union [`Union{}`](https://docs.julialang.org/en/v1/base/base/#Union{}) is the bottom type of Julia.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3429-L3459)\
\
**[`Union{}`](https://docs.julialang.org/en/v1/base/base/#Union{}) — Keyword**\
\
```julia\
Union{}\
```\
\
`Union{}`, the empty [`Union`](https://docs.julialang.org/en/v1/base/base/#Core.Union) of types, is the *bottom* type of the type system. That is, for each `T::Type`, `Union{} <: T`. Also see the subtyping operator's documentation: [`<:`](https://docs.julialang.org/en/v1/base/base/#Core.:%3C:).\
\
As such, `Union{}` is also an *empty*/*uninhabited* type, meaning that it has no values. That is, for each `x`, `isa(x, Union{}) == false`.\
\
`Base.Bottom` is defined as its alias and the type of `Union{}` is `Core.TypeofBottom`.\
\
**Examples**\
\
```julia-repl\
julia> isa(nothing, Union{})\
false\
\
julia> Union{} <: Int\
true\
\
julia> typeof(Union{}) === Core.TypeofBottom\
true\
\
julia> isa(Union{}, Union)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3401-L3426)\
\
**[`Core.TypeofBottom`](https://docs.julialang.org/en/v1/base/base/#Core.TypeofBottom) — Type**\
\
```julia\
Core.TypeofBottom\
```\
\
The singleton type containing only the value `Union{}` (which represents the empty type).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1656-L1660)\
\
**[`Core.UnionAll`](https://docs.julialang.org/en/v1/base/base/#Core.UnionAll) — Type**\
\
```julia\
UnionAll\
```\
\
A union of types over all values of a type parameter. `UnionAll` is used to describe parametric types where the values of some parameters are not known. See the manual section on [UnionAll Types](https://docs.julialang.org/en/v1/manual/types/#UnionAll-Types).\
\
**Examples**\
\
```julia-repl\
julia> typeof(Vector)\
UnionAll\
\
julia> typeof(Vector{Int})\
DataType\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3463-L3477)\
\
**[`Core.Tuple`](https://docs.julialang.org/en/v1/base/base/#Core.Tuple) — Type**\
\
```julia\
Tuple{Types...}\
```\
\
A tuple is a fixed-length container that can hold any values of different types, but cannot be modified (it is immutable). The values can be accessed via indexing. Tuple literals are written with commas and parentheses:\
\
```julia-repl\
julia> (1, 1+1)\
(1, 2)\
\
julia> (1,)\
(1,)\
\
julia> x = (0.0, "hello", 6*7)\
(0.0, "hello", 42)\
\
julia> x[2]\
"hello"\
\
julia> typeof(x)\
Tuple{Float64, String, Int64}\
```\
\
A length-1 tuple must be written with a comma, `(1,)`, since `(1)` would just be a parenthesized value. `()` represents the empty (length-0) tuple.\
\
A tuple can be constructed from an iterator by using a `Tuple` type as constructor:\
\
```julia-repl\
julia> Tuple(["a", 1])\
("a", 1)\
\
julia> Tuple{String, Float64}(["a", 1])\
("a", 1.0)\
```\
\
Tuple types are covariant in their parameters: `Tuple{Int}` is a subtype of `Tuple{Any}`. Therefore `Tuple{Any}` is considered an abstract type, and tuple types are only concrete if their parameters are. Tuples do not have field names; fields are only accessed by index. Tuple types may have any number of parameters.\
\
See the manual section on [Tuple Types](https://docs.julialang.org/en/v1/manual/types/#Tuple-Types).\
\
See also [`Vararg`](https://docs.julialang.org/en/v1/base/base/#Core.Vararg), [`NTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NTuple), [`ntuple`](https://docs.julialang.org/en/v1/base/base/#Base.ntuple), [`tuple`](https://docs.julialang.org/en/v1/base/base/#Core.tuple), [`NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NamedTuple).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3546-L3591)\
\
**[`Core.NTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NTuple) — Type**\
\
```julia\
NTuple{N, T}\
```\
\
A compact way of representing the type for a tuple of length `N` where all elements are of type `T`.\
\
**Examples**\
\
```julia-repl\
julia> isa((1, 2, 3, 4, 5, 6), NTuple{6, Int})\
true\
```\
\
See also [`ntuple`](https://docs.julialang.org/en/v1/base/base/#Base.ntuple).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/tuple.jl#L6-L18)\
\
**[`Core.NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NamedTuple) — Type**\
\
```julia\
NamedTuple\
```\
\
`NamedTuple`s are, as their name suggests, named [`Tuple`](https://docs.julialang.org/en/v1/base/base/#Core.Tuple)s. That is, they're a tuple-like collection of values, where each entry has a unique name, represented as a [`Symbol`](https://docs.julialang.org/en/v1/base/base/#Core.Symbol). Like `Tuple`s, `NamedTuple`s are immutable; neither the names nor the values can be modified in place after construction.\
\
A named tuple can be created as a tuple literal with keys, e.g. `(a=1, b=2)`, or as a tuple literal with semicolon after the opening parenthesis, e.g. `(; a=1, b=2)` (this form also accepts programmatically generated names as described below), or using a `NamedTuple` type as constructor, e.g. `NamedTuple{(:a, :b)}((1,2))`.\
\
Accessing the value associated with a name in a named tuple can be done using field access syntax, e.g. `x.a`, or using [`getindex`](https://docs.julialang.org/en/v1/base/collections/#Base.getindex), e.g. `x[:a]` or `x[(:a, :b)]`. A tuple of the names can be obtained using [`keys`](https://docs.julialang.org/en/v1/base/collections/#Base.keys), and a tuple of the values can be obtained using [`values`](https://docs.julialang.org/en/v1/base/collections/#Base.values).\
\
Iteration over `NamedTuple`s produces the *values* without the names. (See example below.) To iterate over the name-value pairs, use the [`pairs`](https://docs.julialang.org/en/v1/base/collections/#Base.pairs) function.\
\
The [`@NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Base.@NamedTuple) macro can be used for conveniently declaring `NamedTuple` types.\
\
**Examples**\
\
```julia-repl\
julia> x = (a=1, b=2)\
(a = 1, b = 2)\
\
julia> x.a\
1\
\
julia> x[:a]\
1\
\
julia> x[(:a,)]\
(a = 1,)\
\
julia> keys(x)\
(:a, :b)\
\
julia> values(x)\
(1, 2)\
\
julia> collect(x)\
2-element Vector{Int64}:\
 1\
 2\
\
julia> collect(pairs(x))\
2-element Vector{Pair{Symbol, Int64}}:\
 :a => 1\
 :b => 2\
```\
\
In a similar fashion as to how one can define keyword arguments programmatically, a named tuple can be created by giving pairs `name::Symbol => value` after a semicolon inside a tuple literal. This and the `name=value` syntax can be mixed:\
\
```julia-repl\
julia> (; :a => 1, :b => 2, c=3)\
(a = 1, b = 2, c = 3)\
```\
\
The name-value pairs can also be provided by splatting a named tuple or any iterator that yields two-value collections holding each a symbol as first value:\
\
```julia-repl\
julia> keys = (:a, :b, :c); values = (1, 2, 3);\
\
julia> NamedTuple{keys}(values)\
(a = 1, b = 2, c = 3)\
\
julia> (; (keys .=> values)...)\
(a = 1, b = 2, c = 3)\
\
julia> nt1 = (a=1, b=2);\
\
julia> nt2 = (c=3, d=4);\
\
julia> (; nt1..., nt2..., b=20) # the final b overwrites the value from nt1\
(a = 1, b = 20, c = 3, d = 4)\
\
julia> (; zip(keys, values)...) # zip yields tuples such as (:a, 1)\
(a = 1, b = 2, c = 3)\
```\
\
As in keyword arguments, identifiers and dot expressions imply names:\
\
```julia-repl\
julia> x = 0\
0\
\
julia> t = (; x)\
(x = 0,)\
\
julia> (; t.x)\
(x = 0,)\
```\
\
Implicit names from identifiers and dot expressions are available as of Julia 1.5.\
\
Use of `getindex` methods with multiple `Symbol`s is available as of Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/namedtuple.jl#L5-L112)\
\
**[`Base.@NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Base.@NamedTuple) — Macro**\
\
```julia\
@NamedTuple{key1::Type1, key2::Type2, ...}\
@NamedTuple begin key1::Type1; key2::Type2; ...; end\
```\
\
This macro gives a more convenient syntax for declaring `NamedTuple` types. It returns a `NamedTuple` type with the given keys and types, equivalent to `NamedTuple{(:key1, :key2, ...), Tuple{Type1,Type2,...}}`. If the `::Type` declaration is omitted, it is taken to be `Any`. The `begin ... end` form allows the declarations to be split across multiple lines (similar to a `struct` declaration), but is otherwise equivalent. The `NamedTuple` macro is used when printing `NamedTuple` types to e.g. the REPL.\
\
For example, the tuple `(a=3.1, b="hello")` has a type `NamedTuple{(:a, :b), Tuple{Float64, String}}`, which can also be declared via `@NamedTuple` as:\
\
```julia-repl\
julia> @NamedTuple{a::Float64, b::String}\
@NamedTuple{a::Float64, b::String}\
\
julia> @NamedTuple begin\
           a::Float64\
           b::String\
       end\
@NamedTuple{a::Float64, b::String}\
```\
\
This macro is available as of Julia 1.5.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/namedtuple.jl#L487-L513)\
\
**[`Base.@Kwargs`](https://docs.julialang.org/en/v1/base/base/#Base.@Kwargs) — Macro**\
\
```julia\
@Kwargs{key1::Type1, key2::Type2, ...}\
```\
\
This macro gives a convenient way to construct the type representation of keyword arguments from the same syntax as [`@NamedTuple`](https://docs.julialang.org/en/v1/base/base/#Base.@NamedTuple). For example, when we have a function call like `func([positional arguments]; kw1=1.0, kw2="2")`, we can use this macro to construct the internal type representation of the keyword arguments as `@Kwargs{kw1::Float64, kw2::String}`. The macro syntax is specifically designed to simplify the signature type of a keyword method when it is printed in the stack trace view.\
\
```julia\
julia> @Kwargs{init::Int} # the internal representation of keyword arguments\
Base.Pairs{Symbol, Int64, Nothing, @NamedTuple{init::Int64}}\
\
julia> sum("julia"; init=1)\
ERROR: MethodError: no method matching +(::Char, ::Char)\
The function `+` exists, but no method is defined for this combination of argument types.\
\
Closest candidates are:\
  +(::Any, ::Any, ::Any, ::Any...)\
   @ Base operators.jl:585\
  +(::Integer, ::AbstractChar)\
   @ Base char.jl:247\
  +(::T, ::Integer) where T<:AbstractChar\
   @ Base char.jl:237\
\
Stacktrace:\
  [1] add_sum(x::Char, y::Char)\
    @ Base ./reduce.jl:24\
  [2] BottomRF\
    @ Base ./reduce.jl:86 [inlined]\
  [3] _foldl_impl(op::Base.BottomRF{typeof(Base.add_sum)}, init::Int64, itr::String)\
    @ Base ./reduce.jl:62\
  [4] foldl_impl(op::Base.BottomRF{typeof(Base.add_sum)}, nt::Int64, itr::String)\
    @ Base ./reduce.jl:48 [inlined]\
  [5] mapfoldl_impl(f::typeof(identity), op::typeof(Base.add_sum), nt::Int64, itr::String)\
    @ Base ./reduce.jl:44 [inlined]\
  [6] mapfoldl(f::typeof(identity), op::typeof(Base.add_sum), itr::String; init::Int64)\
    @ Base ./reduce.jl:175 [inlined]\
  [7] mapreduce(f::typeof(identity), op::typeof(Base.add_sum), itr::String; kw::@Kwargs{init::Int64})\
    @ Base ./reduce.jl:307 [inlined]\
  [8] sum(f::typeof(identity), a::String; kw::@Kwargs{init::Int64})\
    @ Base ./reduce.jl:535 [inlined]\
  [9] sum(a::String; kw::@Kwargs{init::Int64})\
    @ Base ./reduce.jl:564 [inlined]\
 [10] top-level scope\
    @ REPL[12]:1\
```\
\
This macro is available as of Julia 1.10.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/namedtuple.jl#L525-L577)\
\
**[`Base.Val`](https://docs.julialang.org/en/v1/base/base/#Base.Val) — Type**\
\
```julia\
Val(c)\
```\
\
Return `Val{c}()`, which contains no run-time data. Types like this can be used to pass the information between functions through the value `c`, which must be an `isbits` value or a `Symbol`. The intent of this construct is to be able to dispatch on constants directly (at compile time) without having to test the value of the constant at run time.\
\
**Examples**\
\
```julia-repl\
julia> f(::Val{true}) = "Good"\
f (generic function with 1 method)\
\
julia> f(::Val{false}) = "Bad"\
f (generic function with 2 methods)\
\
julia> f(Val(true))\
"Good"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L1072-L1091)\
\
**[`Core.Vararg`](https://docs.julialang.org/en/v1/base/base/#Core.Vararg) — Constant**\
\
```julia\
Vararg{T,N}\
```\
\
The last parameter of a tuple type [`Tuple`](https://docs.julialang.org/en/v1/base/base/#Core.Tuple) can be the special value `Vararg`, which denotes any number of trailing elements. `Vararg{T,N}` corresponds to exactly `N` elements of type `T`. Finally `Vararg{T}` corresponds to zero or more elements of type `T`. `Vararg` tuple types are used to represent the arguments accepted by varargs methods (see the section on [Varargs Functions](https://docs.julialang.org/en/v1/manual/functions/#Varargs-Functions) in the manual.)\
\
See also [`NTuple`](https://docs.julialang.org/en/v1/base/base/#Core.NTuple).\
\
**Examples**\
\
```julia-repl\
julia> mytupletype = Tuple{AbstractString, Vararg{Int}}\
Tuple{AbstractString, Vararg{Int64}}\
\
julia> isa(("1",), mytupletype)\
true\
\
julia> isa(("1",1), mytupletype)\
true\
\
julia> isa(("1",1,2), mytupletype)\
true\
\
julia> isa(("1",1,2,3.0), mytupletype)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3516-L3543)\
\
**[`Core.Nothing`](https://docs.julialang.org/en/v1/base/base/#Core.Nothing) — Type**\
\
```julia\
Nothing\
```\
\
A type with no fields that is the type of [`nothing`](https://docs.julialang.org/en/v1/base/constants/#Core.nothing).\
\
See also: [`isnothing`](https://docs.julialang.org/en/v1/base/base/#Base.isnothing), [`Some`](https://docs.julialang.org/en/v1/base/base/#Base.Some), [`Missing`](https://docs.julialang.org/en/v1/base/base/#Base.Missing).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1635-L1641)\
\
**[`Base.isnothing`](https://docs.julialang.org/en/v1/base/base/#Base.isnothing) — Function**\
\
```julia\
isnothing(x)\
```\
\
Return `true` if `x === nothing`, and return `false` if not.\
\
This function requires at least Julia 1.1.\
\
See also [`something`](https://docs.julialang.org/en/v1/base/base/#Base.something), [`Base.notnothing`](https://docs.julialang.org/en/v1/base/base/#Base.notnothing), [`ismissing`](https://docs.julialang.org/en/v1/base/base/#Base.ismissing).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/some.jl#L57-L66)\
\
**[`Base.notnothing`](https://docs.julialang.org/en/v1/base/base/#Base.notnothing) — Function**\
\
```julia\
notnothing(x)\
```\
\
Throw an error if `x === nothing`, and return `x` if not.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/some.jl#L49-L53)\
\
**[`Base.Some`](https://docs.julialang.org/en/v1/base/base/#Base.Some) — Type**\
\
```julia\
Some{T}\
```\
\
A wrapper type used in `Union{Some{T}, Nothing}` to distinguish between the absence of a value ([`nothing`](https://docs.julialang.org/en/v1/base/constants/#Core.nothing)) and the presence of a `nothing` value (i.e. `Some(nothing)`).\
\
Use [`something`](https://docs.julialang.org/en/v1/base/base/#Base.something) to access the value wrapped by a `Some` object.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/some.jl#L3-L10)\
\
**[`Base.something`](https://docs.julialang.org/en/v1/base/base/#Base.something) — Function**\
\
```julia\
something(x...)\
```\
\
Return the first value in the arguments which is not equal to [`nothing`](https://docs.julialang.org/en/v1/base/constants/#Core.nothing), if any. Otherwise throw an error. Arguments of type [`Some`](https://docs.julialang.org/en/v1/base/base/#Base.Some) are unwrapped.\
\
See also [`coalesce`](https://docs.julialang.org/en/v1/base/base/#Base.coalesce), [`skipmissing`](https://docs.julialang.org/en/v1/base/base/#Base.skipmissing), [`@something`](https://docs.julialang.org/en/v1/base/base/#Base.@something).\
\
**Examples**\
\
```julia-repl\
julia> something(nothing, 1)\
1\
\
julia> something(Some(1), nothing)\
1\
\
julia> something(Some(nothing), 2) === nothing\
true\
\
julia> something(missing, nothing)\
missing\
\
julia> something(nothing, nothing)\
ERROR: ArgumentError: No value arguments present\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/some.jl#L70-L96)\
\
**[`Base.@something`](https://docs.julialang.org/en/v1/base/base/#Base.@something) — Macro**\
\
```julia\
@something(x...)\
```\
\
Short-circuiting version of [`something`](https://docs.julialang.org/en/v1/base/base/#Base.something).\
\
**Examples**\
\
```julia-repl\
julia> f(x) = (println("f($x)"); nothing);\
\
julia> a = 1;\
\
julia> a = @something a f(2) f(3) error("Unable to find default for `a`")\
1\
\
julia> b = nothing;\
\
julia> b = @something b f(2) f(3) error("Unable to find default for `b`")\
f(2)\
f(3)\
ERROR: Unable to find default for `b`\
[...]\
\
julia> b = @something b f(2) f(3) Some(nothing)\
f(2)\
f(3)\
\
julia> b === nothing\
true\
```\
\
This macro is available as of Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/some.jl#L105-L137)\
\
**[`Base.Enums.Enum`](https://docs.julialang.org/en/v1/base/base/#Base.Enums.Enum) — Type**\
\
```julia\
Enum{T<:Integer}\
```\
\
The abstract supertype of all enumerated types defined with [`@enum`](https://docs.julialang.org/en/v1/base/base/#Base.Enums.@enum).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/Enums.jl#L10-L14)\
\
**[`Base.Enums.@enum`](https://docs.julialang.org/en/v1/base/base/#Base.Enums.@enum) — Macro**\
\
```julia\
@enum EnumName[::BaseType] value1[=x] value2[=y]\
```\
\
Create an `Enum{BaseType}` subtype with name `EnumName` and enum member values of `value1` and `value2` with optional assigned values of `x` and `y`, respectively. `EnumName` can be used just like other types and enum member values as regular values, such as\
\
**Examples**\
\
```julia-repl\
julia> @enum Fruit apple=1 orange=2 kiwi=3\
\
julia> f(x::Fruit) = "I'm a Fruit with value: $(Int(x))"\
f (generic function with 1 method)\
\
julia> f(apple)\
"I'm a Fruit with value: 1"\
\
julia> Fruit(1)\
apple::Fruit = 1\
```\
\
Values can also be specified inside a `begin` block, e.g.\
\
```julia\
@enum EnumName begin\
    value1\
    value2\
end\
```\
\
`BaseType`, which defaults to [`Int32`](https://docs.julialang.org/en/v1/base/numbers/#Core.Int32), must be a primitive subtype of `Integer`. Member values can be converted between the enum type and `BaseType`. `read` and `write` perform these conversions automatically. In case the enum is created with a non-default `BaseType`, `Integer(value1)` will return the integer `value1` with the type `BaseType`.\
\
To list all the instances of an enum use `instances`, e.g.\
\
```julia-repl\
julia> instances(Fruit)\
(apple, orange, kiwi)\
```\
\
It is possible to construct a symbol from an enum instance:\
\
```julia-repl\
julia> Symbol(apple)\
:apple\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/Enums.jl#L95-L143)\
\
**[`Core.Expr`](https://docs.julialang.org/en/v1/base/base/#Core.Expr) — Type**\
\
```julia\
Expr(head::Symbol, args...)\
```\
\
A type representing compound expressions in parsed julia code (ASTs). Each expression consists of a `head` `Symbol` identifying which kind of expression it is (e.g. a call, for loop, conditional statement, etc.), and subexpressions (e.g. the arguments of a call). The subexpressions are stored in a `Vector{Any}` field called `args`.\
\
See the manual chapter on [Metaprogramming](https://docs.julialang.org/en/v1/manual/metaprogramming/#Metaprogramming) and the developer documentation [Julia ASTs](https://docs.julialang.org/en/v1/devdocs/ast/#Julia-ASTs).\
\
**Examples**\
\
```julia-repl\
julia> Expr(:call, :+, 1, 2)\
:(1 + 2)\
\
julia> dump(:(a ? b : c))\
Expr\
  head: Symbol if\
  args: Array{Any}((3,))\
    1: Symbol a\
    2: Symbol b\
    3: Symbol c\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L712-L737)\
\
**[`Core.Symbol`](https://docs.julialang.org/en/v1/base/base/#Core.Symbol) — Type**\
\
```julia\
Symbol\
```\
\
The type of object used to represent identifiers in parsed julia code (ASTs). Also often used as a name or label to identify an entity (e.g. as a dictionary key). `Symbol`s can be entered using the `:` quote operator:\
\
```julia-repl\
julia> :name\
:name\
\
julia> typeof(:name)\
Symbol\
\
julia> x = 42\
42\
\
julia> eval(:x)\
42\
```\
\
`Symbol`s can also be constructed from strings or other values by calling the constructor `Symbol(x...)`.\
\
`Symbol`s are immutable and their implementation re-uses the same object for all `Symbol`s with the same name.\
\
Unlike strings, `Symbol`s are "atomic" or "scalar" entities that do not support iteration over characters.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2417-L2444)\
\
**[`Core.Symbol`](https://docs.julialang.org/en/v1/base/base/#Core.Symbol-Tuple) — Method**\
\
```julia\
Symbol(x...)::Symbol\
```\
\
Create a [`Symbol`](https://docs.julialang.org/en/v1/base/base/#Core.Symbol) by concatenating the string representations of the arguments together.\
\
**Examples**\
\
```julia-repl\
julia> Symbol("my", "name")\
:myname\
\
julia> Symbol("day", 4)\
:day4\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2447-L2460)\
\
**[`Core.Module`](https://docs.julialang.org/en/v1/base/base/#Core.Module) — Type**\
\
```julia\
Module\
```\
\
A `Module` is a separate global variable workspace. See [`module`](https://docs.julialang.org/en/v1/base/base/#module) and the [manual section about modules](https://docs.julialang.org/en/v1/manual/modules/#modules) for details.\
\
```julia\
Module(name::Symbol=:anonymous, std_imports=true, default_names=true)\
```\
\
Return a module with the specified name. A `baremodule` corresponds to `Module(:ModuleName, false)`\
\
An empty module containing no names at all can be created with `Module(:ModuleName, false, false)`. This module will not import `Base` or `Core` and does not contain a reference to itself.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3796-L3807)\
\
## [Generic Functions](https://docs.julialang.org/en/v1/base/base/#Generic-Functions)\
\
**[`Core.Function`](https://docs.julialang.org/en/v1/base/base/#Core.Function) — Type**\
\
```julia\
Function\
```\
\
Abstract type of all functions.\
\
**Examples**\
\
```julia-repl\
julia> isa(+, Function)\
true\
\
julia> typeof(sin)\
typeof(sin) (singleton type of function sin, subtype of Function)\
\
julia> ans <: Function\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1713-L1729)\
\
**[`Base.hasmethod`](https://docs.julialang.org/en/v1/base/base/#Base.hasmethod) — Function**\
\
```julia\
hasmethod(f, t::Type{<:Tuple}[, kwnames]; world=get_world_counter())::Bool\
```\
\
Determine whether the given generic function has a method matching the given `Tuple` of argument types with the upper bound of world age given by `world`.\
\
If a tuple of keyword argument names `kwnames` is provided, this also checks whether the method of `f` matching `t` has the given keyword argument names. If the matching method accepts a variable number of keyword arguments, e.g. with `kwargs...`, any names given in `kwnames` are considered valid. Otherwise the provided names must be a subset of the method's keyword arguments.\
\
See also [`applicable`](https://docs.julialang.org/en/v1/base/base/#Core.applicable).\
\
Providing keyword argument names requires Julia 1.2 or later.\
\
**Examples**\
\
```julia-repl\
julia> hasmethod(length, Tuple{Array})\
true\
\
julia> f(; oranges=0) = oranges;\
\
julia> hasmethod(f, Tuple{}, (:oranges,))\
true\
\
julia> hasmethod(f, Tuple{}, (:apples, :bananas))\
false\
\
julia> g(; xs...) = 4;\
\
julia> hasmethod(g, Tuple{}, (:a, :b, :c, :d))  # g accepts arbitrary kwargs\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1044-L1079)\
\
**[`Core.applicable`](https://docs.julialang.org/en/v1/base/base/#Core.applicable) — Function**\
\
```julia\
applicable(f, args...)::Bool\
```\
\
Determine whether the given generic function has a method applicable to the given arguments.\
\
See also [`hasmethod`](https://docs.julialang.org/en/v1/base/base/#Base.hasmethod).\
\
**Examples**\
\
```julia-repl\
julia> function f(x, y)\
           x + y\
       end;\
\
julia> applicable(f, 1)\
false\
\
julia> applicable(f, 1, 2)\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2056-L2075)\
\
**[`Base.isambiguous`](https://docs.julialang.org/en/v1/base/base/#Base.isambiguous) — Function**\
\
```julia\
Base.isambiguous(m1, m2; ambiguous_bottom=false)::Bool\
```\
\
Determine whether two methods `m1` and `m2` may be ambiguous for some call signature. This test is performed in the context of other methods of the same function; in isolation, `m1` and `m2` might be ambiguous, but if a third method resolving the ambiguity has been defined, this returns `false`. Alternatively, in isolation `m1` and `m2` might be ordered, but if a third method cannot be sorted with them, they may cause an ambiguity together.\
\
For parametric types, the `ambiguous_bottom` keyword argument controls whether `Union{}` counts as an ambiguous intersection of type parameters – when `true`, it is considered ambiguous, when `false` it is not.\
\
**Examples**\
\
```julia-repl\
julia> foo(x::Complex{<:Integer}) = 1\
foo (generic function with 1 method)\
\
julia> foo(x::Complex{<:Rational}) = 2\
foo (generic function with 2 methods)\
\
julia> m1, m2 = collect(methods(foo));\
\
julia> typeintersect(m1.sig, m2.sig)\
Tuple{typeof(foo), Complex{Union{}}}\
\
julia> Base.isambiguous(m1, m2, ambiguous_bottom=true)\
true\
\
julia> Base.isambiguous(m1, m2, ambiguous_bottom=false)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1155-L1188)\
\
**[`Core.invoke`](https://docs.julialang.org/en/v1/base/base/#Core.invoke) — Function**\
\
```julia\
invoke(f, argtypes::Type, args...; kwargs...)\
invoke(f, argtypes::Method, args...; kwargs...)\
invoke(f, argtypes::CodeInstance, args...; kwargs...)\
```\
\
Invoke a method for the given generic function `f` matching the specified types `argtypes` on the specified arguments `args` and passing the keyword arguments `kwargs`. The arguments `args` must conform with the specified types in `argtypes`, i.e. conversion is not automatically performed. This method allows invoking a method other than the most specific matching method, which is useful when the behavior of a more general definition is explicitly needed (often as part of the implementation of a more specific method of the same function). However, because this means the runtime must do more work, `invoke` is generally also slower–sometimes significantly so–than doing normal dispatch with a regular call.\
\
Be careful when using `invoke` for functions that you don't write. What definition is used for given `argtypes` is an implementation detail unless the function is explicitly states that calling with certain `argtypes` is a part of public API. For example, the change between `f1` and `f2` in the example below is usually considered compatible because the change is invisible by the caller with a normal (non-`invoke`) call. However, the change is visible if you use `invoke`.\
\
**Passing a `Method` instead of a signature**\
\
The `argtypes` argument may be a `Method`, in which case the ordinary method table lookup is bypassed entirely and the given method is invoked directly. Needing this feature is uncommon. Note in particular that the specified `Method` may be entirely unreachable from ordinary dispatch (or ordinary invoke), e.g. because it was replaced or fully covered by more specific methods. If the method is part of the ordinary method table, this call behaves similar to `invoke(f, method.sig, args...)`.\
\
Passing a `Method` requires Julia 1.12.\
\
**Passing a `CodeInstance` instead of a signature**\
\
The `argtypes` argument may be a `CodeInstance`, bypassing both method lookup and specialization. The semantics of this invocation are similar to a function pointer call of the `CodeInstance`'s `invoke` pointer. It is an error to invoke a `CodeInstance` with arguments that do not match its parent `MethodInstance` or from a world age not included in the `min_world`/`max_world` range. It is undefined behavior to invoke a `CodeInstance` whose behavior does not match the constraints specified in its fields. For some code instances with `owner !== nothing` (i.e. those generated by external compilers), it may be an error to invoke them after passing through precompilation. This is an advanced interface intended for use with external compiler plugins.\
\
Passing a `CodeInstance` requires Julia 1.12.\
\
**Examples**\
\
```julia-repl\
julia> f(x::Real) = x^2;\
\
julia> f(x::Integer) = 1 + invoke(f, Tuple{Real}, x);\
\
julia> f(2)\
5\
\
julia> f1(::Integer) = Integer\
       f1(::Real) = Real;\
\
julia> f2(x::Real) = _f2(x)\
       _f2(::Integer) = Integer\
       _f2(_) = Real;\
\
julia> f1(1)\
Integer\
\
julia> f2(1)\
Integer\
\
julia> invoke(f1, Tuple{Real}, 1)\
Real\
\
julia> invoke(f2, Tuple{Real}, 1)\
Integer\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2078-L2151)\
\
**[`Base.@invoke`](https://docs.julialang.org/en/v1/base/base/#Base.@invoke) — Macro**\
\
```julia\
@invoke f(arg::T, ...; kwargs...)\
```\
\
Provides a convenient way to call [`invoke`](https://docs.julialang.org/en/v1/base/base/#Core.invoke) by expanding `@invoke f(arg1::T1, arg2::T2; kwargs...)` to `invoke(f, Tuple{T1,T2}, arg1, arg2; kwargs...)`. When an argument's type annotation is omitted, it's replaced with `Core.Typeof` that argument. To invoke a method where an argument is untyped or explicitly typed as `Any`, annotate the argument with `::Any`.\
\
It also supports the following syntax:\
\
- `@invoke (x::X).f` expands to `invoke(getproperty, Tuple{X,Symbol}, x, :f)`\
- `@invoke (x::X).f = v::V` expands to `invoke(setproperty!, Tuple{X,Symbol,V}, x, :f, v)`\
- `@invoke (xs::Xs)[i::I]` expands to `invoke(getindex, Tuple{Xs,I}, xs, i)`\
- `@invoke (xs::Xs)[i::I] = v::V` expands to `invoke(setindex!, Tuple{Xs,V,I}, xs, v, i)`\
\
**Examples**\
\
```julia-repl\
julia> @macroexpand @invoke f(x::T, y)\
:(Core.invoke(f, Base.Tuple{T, Core.Typeof(y)}, x, y))\
\
julia> @invoke 420::Integer % Unsigned\
0x00000000000001a4\
\
julia> @macroexpand @invoke (x::X).f\
:(Core.invoke(Base.getproperty, Base.Tuple{X, Core.Typeof(:f)}, x, :f))\
\
julia> @macroexpand @invoke (x::X).f = v::V\
:(Core.invoke(Base.setproperty!, Base.Tuple{X, Core.Typeof(:f), V}, x, :f, v))\
\
julia> @macroexpand @invoke (xs::Xs)[i::I]\
:(Core.invoke(Base.getindex, Base.Tuple{Xs, I}, xs, i))\
\
julia> @macroexpand @invoke (xs::Xs)[i::I] = v::V\
:(Core.invoke(Base.setindex!, Base.Tuple{Xs, V, I}, xs, v, i))\
```\
\
This macro requires Julia 1.7 or later.\
\
This macro is exported as of Julia 1.9.\
\
The additional syntax is supported as of Julia 1.10.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1274-L1319)\
\
**[`Base.invokelatest`](https://docs.julialang.org/en/v1/base/base/#Base.invokelatest) — Function**\
\
```julia\
invokelatest(f, args...; kwargs...)\
```\
\
Calls `f(args...; kwargs...)`, but guarantees that the most recent method of `f` will be executed. This is useful in specialized circumstances, e.g. long-running event loops or callback functions that may call obsolete versions of a function `f`. (The drawback is that `invokelatest` is somewhat slower than calling `f` directly, and the type of the result cannot be inferred by the compiler.)\
\
Prior to Julia 1.9, this function was not exported, and was called as `Base.invokelatest`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/Base_compiler.jl#L234-L246)\
\
**[`Base.@invokelatest`](https://docs.julialang.org/en/v1/base/base/#Base.@invokelatest) — Macro**\
\
```julia\
@invokelatest f(args...; kwargs...)\
```\
\
Provides a convenient way to call [`invokelatest`](https://docs.julialang.org/en/v1/base/base/#Base.invokelatest). `@invokelatest f(args...; kwargs...)` will simply be expanded into `Base.invokelatest(f, args...; kwargs...)`.\
\
It also supports the following syntax:\
\
- `@invokelatest x.f` expands to `Base.invokelatest(getproperty, x, :f)`\
- `@invokelatest x.f = v` expands to `Base.invokelatest(setproperty!, x, :f, v)`\
- `@invokelatest xs[i]` expands to `Base.invokelatest(getindex, xs, i)`\
- `@invokelatest xs[i] = v` expands to `Base.invokelatest(setindex!, xs, v, i)`\
\
If `f` is a global, it will be resolved consistently in the (latest) world as the call target. However, all other arguments (as well as `f` itself if it is not a literal global) will be evaluated in the current world age.\
\
This macro requires Julia 1.7 or later.\
\
Prior to Julia 1.9, this macro was not exported, and was called as `Base.@invokelatest`.\
\
The additional `x.f` and `xs[i]` syntax requires Julia 1.10.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1353-L1380)\
\
**[`new`](https://docs.julialang.org/en/v1/base/base/#new) — Keyword**\
\
```julia\
new, or new{A,B,...}\
```\
\
Special function available to inner constructors which creates a new object of the type. The form new{A,B,...} explicitly specifies values of parameters for parametric types. See the manual section on [Inner Constructor Methods](https://docs.julialang.org/en/v1/manual/constructors/#man-inner-constructor-methods) for more information.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1552-L1559)\
\
**[`Base.:|>`](https://docs.julialang.org/en/v1/base/base/#Base.:|%3E) — Function**\
\
```julia\
|>(x, f)\
```\
\
Infix operator which applies function `f` to the argument `x`. This allows `f(g(x))` to be written `x |> g |> f`. When used with anonymous functions, parentheses are typically required around the definition to get the intended chain.\
\
**Examples**\
\
```julia-repl\
julia> 4 |> inv\
0.25\
\
julia> [2, 3, 5] |> sum |> inv\
0.1\
\
julia> [0 1; 2 3] .|> (x -> x^2) |> sum\
14\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L963-L982)\
\
**[`Base.:∘`](https://docs.julialang.org/en/v1/base/base/#Base.:%E2%88%98) — Function**\
\
```julia\
f ∘ g\
```\
\
Compose functions: i.e. `(f ∘ g)(args...; kwargs...)` means `f(g(args...; kwargs...))`. The `∘` symbol can be entered in the Julia REPL (and most editors, appropriately configured) by typing `\circ<tab>`.\
\
Function composition also works in prefix form: `∘(f, g)` is the same as `f ∘ g`. The prefix form supports composition of multiple functions: `∘(f, g, h) = f ∘ g ∘ h` and splatting `∘(fs...)` for composing an iterable collection of functions. The last argument to `∘` execute first.\
\
Multiple function composition requires at least Julia 1.4.\
\
Composition of one function ∘(f) requires at least Julia 1.5.\
\
Using keyword arguments requires at least Julia 1.7.\
\
**Examples**\
\
```julia-repl\
julia> map(uppercase∘first, ["apple", "banana", "carrot"])\
3-element Vector{Char}:\
 'A': ASCII/Unicode U+0041 (category Lu: Letter, uppercase)\
 'B': ASCII/Unicode U+0042 (category Lu: Letter, uppercase)\
 'C': ASCII/Unicode U+0043 (category Lu: Letter, uppercase)\
\
julia> (==(6)∘length).(["apple", "banana", "carrot"])\
3-element BitVector:\
 0\
 1\
 1\
\
julia> fs = [\
           x -> 2x\
           x -> x-1\
           x -> x/2\
           x -> x+1\
       ];\
\
julia> ∘(fs...)(3)\
2.0\
```\
\
See also [`ComposedFunction`](https://docs.julialang.org/en/v1/base/base/#Base.ComposedFunction), [`!f::Function`](https://docs.julialang.org/en/v1/base/math/#Base.:!).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1021-L1066)\
\
**[`Base.ComposedFunction`](https://docs.julialang.org/en/v1/base/base/#Base.ComposedFunction) — Type**\
\
```julia\
ComposedFunction{Outer,Inner} <: Function\
```\
\
Represents the composition of two callable objects `outer::Outer` and `inner::Inner`. That is\
\
```julia\
ComposedFunction(outer, inner)(args...; kw...) === outer(inner(args...; kw...))\
```\
\
The preferred way to construct an instance of `ComposedFunction` is to use the composition operator [`∘`](https://docs.julialang.org/en/v1/base/base/#Base.:%E2%88%98):\
\
```julia-repl\
julia> sin ∘ cos === ComposedFunction(sin, cos)\
true\
\
julia> typeof(sin∘cos)\
ComposedFunction{typeof(sin), typeof(cos)}\
```\
\
The composed pieces are stored in the fields of `ComposedFunction` and can be retrieved as follows:\
\
```julia-repl\
julia> composition = sin ∘ cos\
sin ∘ cos\
\
julia> composition.outer === sin\
true\
\
julia> composition.inner === cos\
true\
```\
\
ComposedFunction requires at least Julia 1.6. In earlier versions `∘` returns an anonymous function instead.\
\
See also [`∘`](https://docs.julialang.org/en/v1/base/base/#Base.:%E2%88%98).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1069-L1099)\
\
**[`Base.splat`](https://docs.julialang.org/en/v1/base/base/#Base.splat) — Function**\
\
```julia\
splat(f)\
```\
\
Equivalent to\
\
```julia\
    my_splat(f) = args->f(args...)\
```\
\
i.e. given a function returns a new function that takes one argument and splats it into the original function. This is useful as an adaptor to pass a multi-argument function in a context that expects a single argument, but passes a tuple as that single argument.\
\
**Examples**\
\
```julia-repl\
julia> map(splat(+), zip(1:3,4:6))\
3-element Vector{Int64}:\
 5\
 7\
 9\
\
julia> my_add = splat(+)\
splat(+)\
\
julia> my_add((1,2,3))\
6\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1306-L1332)\
\
**[`Base.Fix`](https://docs.julialang.org/en/v1/base/base/#Base.Fix) — Type**\
\
```julia\
Fix{N}(f, x)\
```\
\
A type representing a partially-applied version of a function `f`, with the argument `x` fixed at position `N::Int`. In other words, `Fix{3}(f, x)` behaves similarly to `(y1, y2, y3...; kws...) -> f(y1, y2, x, y3...; kws...)`.\
\
This general functionality requires at least Julia 1.12, while `Fix1` and `Fix2` are available earlier.\
\
When nesting multiple `Fix`, note that the `N` in `Fix{N}` is *relative* to the current available arguments, rather than an absolute ordering on the target function. For example, `Fix{1}(Fix{2}(f, 4), 4)` fixes the first and second arg, while `Fix{2}(Fix{1}(f, 4), 4)` fixes the first and third arg.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1167-L1183)\
\
**[`Base.Fix1`](https://docs.julialang.org/en/v1/base/base/#Base.Fix1) — Type**\
\
Alias for `Fix{1}`. See [`Fix`](https://docs.julialang.org/en/v1/base/base/#Base.Fix).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1208-L1210)\
\
**[`Base.Fix2`](https://docs.julialang.org/en/v1/base/base/#Base.Fix2) — Type**\
\
Alias for `Fix{2}`. See [`Fix`](https://docs.julialang.org/en/v1/base/base/#Base.Fix).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L1213-L1215)\
\
**[`Base.Returns`](https://docs.julialang.org/en/v1/base/base/#Base.Returns) — Type**\
\
```julia\
f = Returns(value)\
```\
\
Create a callable `f` such that `f(args...; kw...) === value` holds.\
\
**Examples**\
\
```julia-repl\
julia> f = Returns(42);\
\
julia> f(1)\
42\
\
julia> f("hello", x=32)\
42\
\
julia> f.value\
42\
```\
\
`Returns` requires at least Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/operators.jl#L988-L1010)\
\
## [Syntax](https://docs.julialang.org/en/v1/base/base/#Syntax)\
\
**[`Core.eval`](https://docs.julialang.org/en/v1/base/base/#Core.eval) — Function**\
\
```julia\
Core.eval(m::Module, expr)\
```\
\
Evaluate an expression in the given module and return the result.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L296-L300)\
\
**[`eval`](https://docs.julialang.org/en/v1/base/base/#eval) — Function**\
\
```julia\
eval(expr)\
```\
\
Evaluate an expression in the global scope of the containing module. Every `Module` (except those defined with `baremodule`) has a private 1-argument definition of `eval`, which evaluates expressions in that module, for use inside that module.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysimg.jl#L45-L51)\
\
**[`Base.@eval`](https://docs.julialang.org/en/v1/base/base/#Base.@eval) — Macro**\
\
```julia\
@eval [mod,] ex\
```\
\
Evaluate an expression with values interpolated into it using `eval`. If two arguments are provided, the first is the module to evaluate in.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L480-L485)\
\
**[`Base.evalfile`](https://docs.julialang.org/en/v1/base/base/#Base.evalfile) — Function**\
\
```julia\
evalfile(path::AbstractString, args::Vector{String}=String[])\
```\
\
Load the file into an anonymous module using [`include`](https://docs.julialang.org/en/v1/base/base/#Base.include), evaluate all expressions, and return the value of the last expression. The optional `args` argument can be used to set the input arguments of the script (i.e. the global `ARGS` variable). Note that definitions (e.g. methods, globals) are evaluated in the anonymous module and do not affect the current module.\
\
**Examples**\
\
```julia-repl\
julia> write("testfile.jl", """\
           @show ARGS\
           1 + 1\
       """);\
\
julia> x = evalfile("testfile.jl", ["ARG1", "ARG2"]);\
ARGS = ["ARG1", "ARG2"]\
\
julia> x\
2\
\
julia> rm("testfile.jl")\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L3161-L3185)\
\
**[`Base.esc`](https://docs.julialang.org/en/v1/base/base/#Base.esc) — Function**\
\
```julia\
esc(e)\
```\
\
Only valid in the context of an [`Expr`](https://docs.julialang.org/en/v1/base/base/#Core.Expr) returned from a macro. Prevents the macro hygiene pass from turning embedded variables into gensym variables. See the [Macros](https://docs.julialang.org/en/v1/manual/metaprogramming/#man-macros) section of the Metaprogramming chapter of the manual for more details and examples.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L856-L862)\
\
**[`Base.@inbounds`](https://docs.julialang.org/en/v1/base/base/#Base.@inbounds) — Macro**\
\
```julia\
@inbounds(blk)\
```\
\
Eliminates array bounds checking within expressions.\
\
In the example below the in-range check for referencing element `i` of array `A` is skipped to improve performance.\
\
```julia\
function sum(A::AbstractArray)\
    r = zero(eltype(A))\
    for i in eachindex(A)\
        @inbounds r += A[i]\
    end\
    return r\
end\
```\
\
Using `@inbounds` may return incorrect results/crashes/corruption for out-of-bounds indices. The user is responsible for checking it manually. Only use `@inbounds` when you are certain that all accesses are in bounds (as undefined behavior, e.g. crashes, might occur if this assertion is violated). For example, using `1:length(A)` instead of `eachindex(A)` in a function like the one above is *not* safely inbounds because the first index of `A` may not be `1` for all user defined types that subtype `AbstractArray`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L913-L940)\
\
**[`Base.@boundscheck`](https://docs.julialang.org/en/v1/base/base/#Base.@boundscheck) — Macro**\
\
```julia\
@boundscheck(blk)\
```\
\
Annotates the expression `blk` as a bounds checking block, allowing it to be elided by [`@inbounds`](https://docs.julialang.org/en/v1/base/base/#Base.@inbounds).\
\
The function in which `@boundscheck` is written must be inlined into its caller in order for `@inbounds` to have effect.\
\
**Examples**\
\
```julia-repl\
julia> @inline function g(A, i)\
           @boundscheck checkbounds(A, i)\
           return "accessing ($A)[$i]"\
       end;\
\
julia> f1() = return g(1:2, -1);\
\
julia> f2() = @inbounds return g(1:2, -1);\
\
julia> f1()\
ERROR: BoundsError: attempt to access 2-element UnitRange{Int64} at index [-1]\
Stacktrace:\
 [1] throw_boundserror(::UnitRange{Int64}, ::Tuple{Int64}) at ./abstractarray.jl:455\
 [2] checkbounds at ./abstractarray.jl:420 [inlined]\
 [3] g at ./none:2 [inlined]\
 [4] f1() at ./none:1\
 [5] top-level scope\
\
julia> f2()\
"accessing (1:2)[-1]"\
```\
\
The `@boundscheck` annotation allows you, as a library writer, to opt-in to allowing *other code* to remove your bounds checks with [`@inbounds`](https://docs.julialang.org/en/v1/base/base/#Base.@inbounds). As noted there, the caller must verify—using information they can access—that their accesses are valid before using `@inbounds`. For indexing into your [`AbstractArray`](https://docs.julialang.org/en/v1/base/arrays/#Core.AbstractArray) subclasses, for example, this involves checking the indices against its [`axes`](https://docs.julialang.org/en/v1/base/arrays/#Base.axes-Tuple{Any}). Therefore, `@boundscheck` annotations should only be added to a [`getindex`](https://docs.julialang.org/en/v1/base/collections/#Base.getindex) or [`setindex!`](https://docs.julialang.org/en/v1/base/collections/#Base.setindex!) implementation after you are certain its behavior is correct.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L865-L908)\
\
**[`Base.@propagate_inbounds`](https://docs.julialang.org/en/v1/base/base/#Base.@propagate_inbounds) — Macro**\
\
```julia\
@propagate_inbounds\
```\
\
Tells the compiler to inline a function while retaining the caller's inbounds context.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L1070-L1074)\
\
**[`Base.@inline`](https://docs.julialang.org/en/v1/base/base/#Base.@inline) — Macro**\
\
```julia\
@inline\
```\
\
Give a hint to the compiler that this function is worth inlining.\
\
Small functions typically do not need the `@inline` annotation, as the compiler does it automatically. By using `@inline` on bigger functions, an extra nudge can be given to the compiler to inline it.\
\
`@inline` can be applied immediately before a function definition or within a function body.\
\
```julia\
# annotate long-form definition\
@inline function longdef(x)\
    ...\
end\
\
# annotate short-form definition\
@inline shortdef(x) = ...\
\
# annotate anonymous function that a `do` block creates\
f() do\
    @inline\
    ...\
end\
```\
\
The usage within a function body requires at least Julia 1.8.\
\
---\
\
```julia\
@inline block\
```\
\
Give a hint to the compiler that calls within `block` are worth inlining.\
\
```julia\
# The compiler will try to inline `f`\
@inline f(...)\
\
# The compiler will try to inline `f`, `g` and `+`\
@inline f(...) + g(...)\
```\
\
A callsite annotation always has the precedence over the annotation applied to the definition of the called function:\
\
```julia\
@noinline function explicit_noinline(args...)\
    # body\
end\
\
let\
    @inline explicit_noinline(args...) # will be inlined\
end\
```\
\
The callsite annotation applies to all calls in the block, including function arguments that are themselves calls:\
\
```julia\
# The compiler will not inline `getproperty`, `g` or `f`\
@noinline f(x.inner, g(y))\
```\
\
When there are nested callsite annotations, the innermost annotation has the precedence:\
\
```julia\
@noinline let a0, b0 = ...\
    a = @inline f(a0)  # the compiler will try to inline this call\
    b = f(b0)          # the compiler will NOT try to inline this call\
    return a, b\
end\
```\
\
Although a callsite annotation will try to force inlining in regardless of the cost model, there are still chances it can't succeed in it. Especially, recursive calls can not be inlined even if they are annotated as `@inline`d.\
\
The callsite annotation requires at least Julia 1.8.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L303-L384)\
\
**[`Base.@noinline`](https://docs.julialang.org/en/v1/base/base/#Base.@noinline) — Macro**\
\
```julia\
@noinline\
```\
\
Give a hint to the compiler that it should not inline a function.\
\
Small functions are typically inlined automatically. By using `@noinline` on small functions, auto-inlining can be prevented.\
\
`@noinline` can be applied immediately before a function definition or within a function body.\
\
```julia\
# annotate long-form definition\
@noinline function longdef(x)\
    ...\
end\
\
# annotate short-form definition\
@noinline shortdef(x) = ...\
\
# annotate anonymous function that a `do` block creates\
f() do\
    @noinline\
    ...\
end\
```\
\
The usage within a function body requires at least Julia 1.8.\
\
---\
\
```julia\
@noinline block\
```\
\
Give a hint to the compiler that it should not inline the calls within `block`.\
\
```julia\
# The compiler will try to not inline `f`\
@noinline f(...)\
\
# The compiler will try to not inline `f`, `g` and `+`\
@noinline f(...) + g(...)\
```\
\
A callsite annotation always has the precedence over the annotation applied to the definition of the called function:\
\
```julia\
@inline function explicit_inline(args...)\
    # body\
end\
\
let\
    @noinline explicit_inline(args...) # will not be inlined\
end\
```\
\
When there are nested callsite annotations, the innermost annotation has the precedence:\
\
```julia\
@inline let a0, b0 = ...\
    a = @noinline f(a0)  # the compiler will NOT try to inline this call\
    b = f(b0)            # the compiler will try to inline this call\
    return a, b\
end\
```\
\
The callsite annotation requires at least Julia 1.8.\
\
---\
\
If the function is trivial (for example returning a constant) it might get inlined anyway.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L389-L461)\
\
**[`Base.@nospecialize`](https://docs.julialang.org/en/v1/base/base/#Base.@nospecialize) — Macro**\
\
```julia\
@nospecialize\
```\
\
Applied to a function argument name, hints to the compiler that the method implementation should not be specialized for different types of that argument, but instead use the declared type for that argument. It can be applied to an argument within a formal argument list, or in the function body. When applied to an argument, the macro must wrap the entire argument expression, e.g., `@nospecialize(x::Real)` or `@nospecialize(i::Integer...)` rather than wrapping just the argument name. When used in a function body, the macro must occur in statement position and before any code.\
\
When used without arguments, it applies to all arguments of the parent scope. In local scope, this means all arguments of the containing function. In global (top-level) scope, this means all methods subsequently defined in the current module.\
\
Specialization can reset back to the default by using [`@specialize`](https://docs.julialang.org/en/v1/base/base/#Base.@specialize).\
\
```julia\
function example_function(@nospecialize x)\
    ...\
end\
\
function example_function(x, @nospecialize(y = 1))\
    ...\
end\
\
function example_function(x, y, z)\
    @nospecialize x y\
    ...\
end\
\
@nospecialize\
f(y) = [x for x in y]\
@specialize\
```\
\
`@nospecialize` affects code generation but not inference: it limits the diversity of the resulting native code, but it does not impose any limitations (beyond the standard ones) on type-inference. Use [`Base.@nospecializeinfer`](https://docs.julialang.org/en/v1/base/base/#Base.@nospecializeinfer) together with `@nospecialize` to additionally suppress inference.\
\
**Examples**\
\
```julia-repl\
julia> f(A::AbstractArray) = g(A)\
f (generic function with 1 method)\
\
julia> @noinline g(@nospecialize(A::AbstractArray)) = A[1]\
g (generic function with 1 method)\
\
julia> @code_typed f([1.0])\
CodeInfo(\
1 ─ %1 =    invoke g(A::AbstractArray)::Float64\
└──      return %1\
) => Float64\
```\
\
Here, the `@nospecialize` annotation results in the equivalent of\
\
```julia\
f(A::AbstractArray) = invoke(g, Tuple{AbstractArray}, A)\
```\
\
ensuring that only one version of native code will be generated for `g`, one that is generic for any `AbstractArray`. However, the specific return type is still inferred for both `g` and `f`, and this is still used in optimizing the callers of `f` and `g`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L52-L122)\
\
**[`Base.@specialize`](https://docs.julialang.org/en/v1/base/base/#Base.@specialize) — Macro**\
\
```julia\
@specialize\
```\
\
Reset the specialization hint for an argument back to the default. For details, see [`@nospecialize`](https://docs.julialang.org/en/v1/base/base/#Base.@nospecialize).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L134-L139)\
\
**[`Base.@nospecializeinfer`](https://docs.julialang.org/en/v1/base/base/#Base.@nospecializeinfer) — Macro**\
\
```julia\
Base.@nospecializeinfer function f(args...)\
    @nospecialize ...\
    ...\
end\
Base.@nospecializeinfer f(@nospecialize args...) = ...\
```\
\
Tells the compiler to infer `f` using the declared types of `@nospecialize`d arguments. This can be used to limit the number of compiler-generated specializations during inference.\
\
**Examples**\
\
```julia-repl\
julia> f(A::AbstractArray) = g(A)\
f (generic function with 1 method)\
\
julia> @noinline Base.@nospecializeinfer g(@nospecialize(A::AbstractArray)) = A[1]\
g (generic function with 1 method)\
\
julia> @code_typed f([1.0])\
CodeInfo(\
1 ─ %1 =    invoke g(A::AbstractArray)::Any\
└──      return %1\
) => Any\
```\
\
In this example, `f` will be inferred for each specific type of `A`, but `g` will only be inferred once with the declared argument type `A::AbstractArray`, meaning that the compiler will not likely see the excessive inference time on it while it can not infer the concrete return type of it. Without the `@nospecializeinfer`, `f([1.0])` would infer the return type of `g` as `Float64`, indicating that inference ran for `g(::Vector{Float64})` despite the prohibition on specialized code generation.\
\
Using `Base.@nospecializeinfer` requires Julia version 1.10.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L1029-L1065)\
\
**[`Base.@constprop`](https://docs.julialang.org/en/v1/base/base/#Base.@constprop) — Macro**\
\
```julia\
Base.@constprop setting [ex]\
```\
\
Control the mode of interprocedural constant propagation for the annotated function.\
\
Two `setting`s are supported:\
\
- `Base.@constprop :aggressive [ex]`: apply constant propagation aggressively. For a method where the return type depends on the value of the arguments, this can yield improved inference results at the cost of additional compile time.\
- `Base.@constprop :none [ex]`: disable constant propagation. This can reduce compile times for functions that Julia might otherwise deem worthy of constant-propagation. Common cases are for functions with `Bool`- or `Symbol`-valued arguments or keyword arguments.\
\
`Base.@constprop` can be applied immediately before a function definition or within a function body.\
\
```julia\
# annotate long-form definition\
Base.@constprop :aggressive function longdef(x)\
    ...\
end\
\
# annotate short-form definition\
Base.@constprop :aggressive shortdef(x) = ...\
\
# annotate anonymous function that a `do` block creates\
f() do\
    Base.@constprop :aggressive\
    ...\
end\
```\
\
The usage within a function body requires at least Julia 1.10.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L466-L500)\
\
**[`Base.gensym`](https://docs.julialang.org/en/v1/base/base/#Base.gensym) — Function**\
\
```julia\
gensym([tag])\
```\
\
Generates a symbol which will not conflict with other variable names (in the same module).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L9-L13)\
\
**[`Base.@gensym`](https://docs.julialang.org/en/v1/base/base/#Base.@gensym) — Macro**\
\
```julia\
@gensym\
```\
\
Generates a gensym symbol for a variable. For example, `@gensym x y` is transformed into `x = gensym("x"); y = gensym("y")`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L21-L26)\
\
**[`var"name"`](https://docs.julialang.org/en/v1/base/base/#var%22name%22) — Keyword**\
\
```julia\
var\
```\
\
The syntax `var"#example#"` refers to a variable named `Symbol("#example#")`, even though `#example#` is not a valid Julia identifier name.\
\
This can be useful for interoperability with programming languages which have different rules for the construction of valid identifiers. For example, to refer to the `R` variable `draw.segments`, you can use `var"draw.segments"` in your Julia code.\
\
It is also used to `show` julia source code which has gone through macro hygiene or otherwise contains variable names which can't be parsed normally.\
\
Note that this syntax requires parser support so it is expanded directly by the parser rather than being implemented as a normal string macro `@var_str`.\
\
This syntax requires at least Julia 1.3.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1598-L1618)\
\
**[`Base.@goto`](https://docs.julialang.org/en/v1/base/base/#Base.@goto) — Macro**\
\
```julia\
@goto name\
```\
\
`@goto name` unconditionally jumps to the statement at the location [`@label name`](https://docs.julialang.org/en/v1/base/base/#Base.@label).\
\
`@label` and `@goto` cannot create jumps to different top-level statements. Attempts cause an error. To still use `@goto`, enclose the `@label` and `@goto` in a block.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L959-L966)\
\
**[`Base.@label`](https://docs.julialang.org/en/v1/base/base/#Base.@label) — Macro**\
\
```julia\
@label name\
```\
\
Labels a statement with the symbolic label `name`. The label marks the end-point of an unconditional jump with [`@goto name`](https://docs.julialang.org/en/v1/base/base/#Base.@goto).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L949-L954)\
\
**[`Base.SimdLoop.@simd`](https://docs.julialang.org/en/v1/base/base/#Base.SimdLoop.@simd) — Macro**\
\
```julia\
@simd\
```\
\
Annotate a `for` loop to allow the compiler to take extra liberties to allow loop re-ordering\
\
This feature is experimental and could change or disappear in future versions of Julia. Incorrect use of the `@simd` macro may cause unexpected results.\
\
The object iterated over in a `@simd for` loop should be a one-dimensional range. By using `@simd`, you are asserting several properties of the loop:\
\
- It is safe to execute iterations in arbitrary or overlapping order, with special consideration for reduction variables.\
- Floating-point operations on reduction variables can be reordered or contracted, possibly causing different results than without `@simd`.\
\
In many cases, Julia is able to automatically vectorize inner for loops without the use of `@simd`. Using `@simd` gives the compiler a little extra leeway to make it possible in more situations. In either case, your inner loop should have the following properties to allow vectorization:\
\
- The loop must be an innermost loop\
- The loop body must be straight-line code. Therefore, [`@inbounds`](https://docs.julialang.org/en/v1/base/base/#Base.@inbounds) is currently needed for all array accesses. The compiler can sometimes turn short `&&`, `||`, and `?:` expressions into straight-line code if it is safe to evaluate all operands unconditionally. Consider using the [`ifelse`](https://docs.julialang.org/en/v1/base/base/#Base.ifelse) function instead of `?:` in the loop if it is safe to do so.\
- Accesses must have a stride pattern and cannot be "gathers" (random-index reads) or "scatters" (random-index writes).\
- The stride should be unit stride.\
\
The `@simd` does not assert by default that the loop is completely free of loop-carried memory dependencies, which is an assumption that can easily be violated in generic code. If you are writing non-generic code, you can use `@simd ivdep for ... end` to also assert that:\
\
- There exists no loop-carried memory dependencies\
- No iteration ever waits on a previous iteration to make forward progress.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/simdloop.jl#L90-L126)\
\
**[`Base.@polly`](https://docs.julialang.org/en/v1/base/base/#Base.@polly) — Macro**\
\
```julia\
@polly\
```\
\
Tells the compiler to apply the polyhedral optimizer Polly to a function.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L1083-L1087)\
\
**[`Base.@generated`](https://docs.julialang.org/en/v1/base/base/#Base.@generated) — Macro**\
\
```julia\
@generated f\
```\
\
`@generated` is used to annotate a function which will be generated. In the body of the generated function, only types of arguments can be read (not the values). The function returns a quoted expression evaluated when the function is called. The `@generated` macro should not be used on functions mutating the global scope or depending on mutable elements.\
\
See [Metaprogramming](https://docs.julialang.org/en/v1/manual/metaprogramming/#Metaprogramming) for further details.\
\
**Examples**\
\
```julia-repl\
julia> @generated function bar(x)\
           if x <: Integer\
               return :(x ^ 2)\
           else\
               return :(x)\
           end\
       end\
bar (generic function with 1 method)\
\
julia> bar(4)\
16\
\
julia> bar("baz")\
"baz"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L1257-L1285)\
\
**[`Base.@assume_effects`](https://docs.julialang.org/en/v1/base/base/#Base.@assume_effects) — Macro**\
\
```julia\
Base.@assume_effects setting... [ex]\
```\
\
Override the compiler's effect modeling. This macro can be used in several contexts:\
\
1. Immediately before a method definition, to override the entire effect modeling of the applied method.\
2. Within a function body without any arguments, to override the entire effect modeling of the enclosing method.\
3. Applied to a code block, to override the local effect modeling of the applied code block.\
\
**Examples**\
\
```julia-repl\
julia> Base.@assume_effects :terminates_locally function fact(x)\
           # usage 1:\
           # this :terminates_locally allows `fact` to be constant-folded\
           res = 1\
           0 ≤ x < 20 || error("bad fact")\
           while x > 1\
               res *= x\
               x -= 1\
           end\
           return res\
       end\
fact (generic function with 1 method)\
\
julia> code_typed() do\
           fact(12)\
       end |> only\
CodeInfo(\
1 ─     return 479001600\
) => Int64\
\
julia> code_typed() do\
           map((2,3,4)) do x\
               # usage 2:\
               # this :terminates_locally allows this anonymous function to be constant-folded\
               Base.@assume_effects :terminates_locally\
               res = 1\
               0 ≤ x < 20 || error("bad fact")\
               while x > 1\
                   res *= x\
                   x -= 1\
               end\
               return res\
           end\
       end |> only\
CodeInfo(\
1 ─     return (2, 6, 24)\
) => Tuple{Int64, Int64, Int64}\
\
julia> code_typed() do\
           map((2,3,4)) do x\
               res = 1\
               0 ≤ x < 20 || error("bad fact")\
               # usage 3:\
               # with this :terminates_locally annotation the compiler skips tainting\
               # `:terminates` effect within this `while` block, allowing the parent\
               # anonymous function to be constant-folded\
               Base.@assume_effects :terminates_locally while x > 1\
                   res *= x\
                   x -= 1\
               end\
               return res\
           end\
       end |> only\
CodeInfo(\
1 ─     return (2, 6, 24)\
) => Tuple{Int64, Int64, Int64}\
```\
\
Using `Base.@assume_effects` requires Julia version 1.8.\
\
The usage within a function body requires at least Julia 1.10.\
\
The code block annotation requires at least Julia 1.11.\
\
Improper use of this macro causes undefined behavior (including crashes, incorrect answers, or other hard to track bugs). Use with care and only as a last resort if absolutely required. Even in such a case, you SHOULD take all possible steps to minimize the strength of the effect assertion (e.g., do not use `:total` if `:nothrow` would have been sufficient).\
\
In general, each `setting` value makes an assertion about the behavior of the function, without requiring the compiler to prove that this behavior is indeed true. These assertions are made for all world ages. It is thus advisable to limit the use of generic functions that may later be extended to invalidate the assumption (which would cause undefined behavior).\
\
The following `setting`s are supported.\
\
- `:consistent`\
- `:effect_free`\
- `:nothrow`\
- `:terminates_globally`\
- `:terminates_locally`\
- `:notaskstate`\
- `:inaccessiblememonly`\
- `:noub`\
- `:noub_if_noinbounds`\
- `:nortcall`\
- `:foldable`\
- `:removable`\
- `:total`\
\
**Extended help**\
\
---\
\
**`:consistent`**\
\
The `:consistent` setting asserts that for egal (`===`) inputs:\
\
- The manner of termination (return value, exception, non-termination) will always be the same.\
- If the method returns, the results will always be egal.\
\
This in particular implies that the method must not return a freshly allocated mutable object. Multiple allocations of mutable objects (even with identical contents) are not egal.\
\
The `:consistent`-cy assertion is made with respect to a particular world range `R`. More formally, write $fᵢ$ for the evaluation of $f$ in world-age $i$, then this setting requires:\
\
\[∀ i ∈ R, j ∈ R, x, y: x ≡ y → fᵢ(x) ≡ fⱼ(y)\]\
\
For `@assume_effects`, the range `R` is `m.primary_world:m.deleted_world` of the annotated or containing method.\
\
For ordinary code instances, `R` is `ci.min_world:ci.max_world`.\
\
A further implication is that `:consistent` functions may not make their return value dependent on the state of the heap or any other global state that is not constant over the given world age range.\
\
The `:consistent`-cy includes all legal rewrites performed by the optimizer. For example, floating-point fastmath operations are not considered `:consistent`, because the optimizer may rewrite them causing the output to not be `:consistent`, even for the same world age (e.g. because one ran in the interpreter, while the other was optimized).\
\
If `:consistent` functions terminate by throwing an exception, that exception itself is not required to meet the egality requirement specified above.\
\
---\
\
**`:effect_free`**\
\
The `:effect_free` setting asserts that the method is free of externally semantically visible side effects. The following is an incomplete list of externally semantically visible side effects:\
\
- Changing the value of a global variable.\
- Mutating the heap (e.g. an array or mutable value), except as noted below\
- Changing the method table (e.g. through calls to eval)\
- File/Network/etc. I/O\
- Task switching\
\
However, the following are explicitly not semantically visible, even if they may be observable:\
\
- Memory allocations (both mutable and immutable)\
- Elapsed time\
- Garbage collection\
- Heap mutations of objects whose lifetime does not exceed the method (i.e. were allocated in the method and do not escape).\
- The returned value (which is externally visible, but not a side effect)\
\
The rule of thumb here is that an externally visible side effect is anything that would affect the execution of the remainder of the program if the function were not executed.\
\
The `:effect_free` assertion is made both for the method itself and any code that is executed by the method. Keep in mind that the assertion must be valid for all world ages and limit use of this assertion accordingly.\
\
---\
\
**`:nothrow`**\
\
The `:nothrow` settings asserts that this method does not throw an exception (i.e. will either always return a value or never return).\
\
It is permissible for `:nothrow` annotated methods to make use of exception handling internally as long as the exception is not rethrown out of the method itself.\
\
If the execution of a method may raise `MethodError`s and similar exceptions, then the method is not considered as `:nothrow`. However, note that environment-dependent errors like `StackOverflowError` or `InterruptException` are not modeled by this effect and thus a method that may result in `StackOverflowError` does not necessarily need to be `!:nothrow` (although it should usually be `!:terminates` too).\
\
---\
\
**`:terminates_globally`**\
\
The `:terminates_globally` settings asserts that this method will eventually terminate (either normally or abnormally), i.e. does not loop indefinitely.\
\
This `:terminates_globally` assertion covers any other methods called by the annotated method.\
\
The compiler will consider this a strong indication that the method will terminate relatively *quickly* and may (if otherwise legal) call this method at compile time. I.e. it is a bad idea to annotate this setting on a method that *technically*, but not *practically*, terminates.\
\
---\
\
**`:terminates_locally`**\
\
The `:terminates_locally` setting is like `:terminates_globally`, except that it only applies to syntactic control flow *within* the annotated method. It is thus a much weaker (and thus safer) assertion that allows for the possibility of non-termination if the method calls some other method that does not terminate.\
\
`:terminates_globally` implies `:terminates_locally`.\
\
---\
\
**`:notaskstate`**\
\
The `:notaskstate` setting asserts that the method does not use or modify the local task state (task local storage, RNG state, etc.) and may thus be safely moved between tasks without observable results.\
\
The implementation of exception handling makes use of state stored in the task object. However, this state is currently not considered to be within the scope of `:notaskstate` and is tracked separately using the `:nothrow` effect.\
\
The `:notaskstate` assertion concerns the state of the *currently running task*. If a reference to a `Task` object is obtained by some other means that does not consider which task is *currently* running, the `:notaskstate` effect need not be tainted. This is true, even if said task object happens to be `===` to the currently running task.\
\
Access to task state usually also results in the tainting of other effects, such as `:effect_free` (if task state is modified) or `:consistent` (if task state is used in the computation of the result). In particular, code that is not `:notaskstate`, but is `:effect_free` and `:consistent` may still be dead-code-eliminated and thus promoted to `:total`.\
\
---\
\
**`:inaccessiblememonly`**\
\
The `:inaccessiblememonly` setting asserts that the method does not access or modify externally accessible mutable memory. This means the method can access or modify mutable memory for newly allocated objects that is not accessible by other methods or top-level execution before return from the method, but it can not access or modify any mutable global state or mutable memory pointed to by its arguments.\
\
Below is an incomplete list of examples that invalidate this assumption:\
\
- a global reference or `getglobal` call to access a mutable global variable\
- a global assignment or `setglobal!` call to perform assignment to a non-constant global variable\
- `setfield!` call that changes a field of a global mutable variable\
\
This `:inaccessiblememonly` assertion covers any other methods called by the annotated method.\
\
---\
\
**`:noub`**\
\
The `:noub` setting asserts that the method will not execute any undefined behavior (for any input). Note that undefined behavior may technically cause the method to violate any other effect assertions (such as `:consistent` or `:effect_free`) as well, but we do not model this, and they assume the absence of undefined behavior.\
\
---\
\
**`:nortcall`**\
\
The `:nortcall` setting asserts that the method does not call `Core.Compiler.return_type`, and that any other methods this method might call also do not call `Core.Compiler.return_type`.\
\
To be precise, this assertion can be used when a call to `Core.Compiler.return_type` is not made at runtime; that is, when the result of `Core.Compiler.return_type` is known exactly at compile time and the call is eliminated by the optimizer. However, since whether the result of `Core.Compiler.return_type` is folded at compile time depends heavily on the compiler's implementation, it is generally risky to assert this if the method in question uses `Core.Compiler.return_type` in any form.\
\
---\
\
**`:foldable`**\
\
This setting is a convenient shortcut for the set of effects that the compiler requires to be guaranteed to constant fold a call at compile time. It is currently equivalent to the following `setting`s:\
\
- `:consistent`\
- `:effect_free`\
- `:terminates_globally`\
- `:noub`\
- `:nortcall`\
\
This list in particular does not include `:nothrow`. The compiler will still attempt constant propagation and note any thrown error at compile time. Note however, that by the `:consistent`-cy requirements, any such annotated call must consistently throw given the same argument values.\
\
An explicit `@inbounds` annotation inside the function will also disable constant folding and not be overridden by `:foldable`.\
\
---\
\
**`:removable`**\
\
This setting is a convenient shortcut for the set of effects that the compiler requires to be guaranteed to delete a call whose result is unused at compile time. It is currently equivalent to the following `setting`s:\
\
- `:effect_free`\
- `:nothrow`\
- `:terminates_globally`\
\
---\
\
**`:total`**\
\
This `setting` is the maximum possible set of effects. It currently implies the following other `setting`s:\
\
- `:consistent`\
- `:effect_free`\
- `:nothrow`\
- `:terminates_globally`\
- `:notaskstate`\
- `:inaccessiblememonly`\
- `:noub`\
- `:nortcall`\
\
`:total` is a very strong assertion and will likely gain additional semantics in future versions of Julia (e.g. if additional effects are added and included in the definition of `:total`). As a result, it should be used with care. Whenever possible, prefer to use the minimum possible set of specific effect assertions required for a particular application. In cases where a large number of effect overrides apply to a set of functions, a custom macro is recommended over the use of `:total`.\
\
---\
\
**Negated effects**\
\
Effect names may be prefixed by `!` to indicate that the effect should be removed from an earlier meta effect. For example, `:total !:nothrow` indicates that while the call is generally total, it may however throw.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L522-L871)\
\
## [Managing deprecations](https://docs.julialang.org/en/v1/base/base/#Managing-deprecations)\
\
**[`Base.@deprecate`](https://docs.julialang.org/en/v1/base/base/#Base.@deprecate) — Macro**\
\
```julia\
@deprecate old new [export_old=true]\
```\
\
Deprecate method `old` and specify the replacement call `new`, defining a new method `old` with the specified signature in the process.\
\
To prevent `old` from being exported, set `export_old` to `false`.\
\
See also [`Base.depwarn()`](https://docs.julialang.org/en/v1/base/base/#Base.depwarn).\
\
As of Julia 1.5, functions defined by `@deprecate` do not print warning when `julia` is run without the `--depwarn=yes` flag set, as the default value of `--depwarn` option is `no`. The warnings are printed from tests run by `Pkg.test()`.\
\
**Examples**\
\
```julia-repl\
julia> @deprecate old_export(x) new(x)\
old_export (generic function with 1 method)\
\
julia> @deprecate old_public(x) new(x) false\
old_public (generic function with 1 method)\
```\
\
Calls to `@deprecate` without explicit type-annotations will define deprecated methods accepting any number of positional and keyword arguments of type `Any`.\
\
Keyword arguments are forwarded when there is no explicit type annotation as of Julia 1.9. For older versions, you can manually forward positional and keyword arguments by doing `@deprecate old(args...; kwargs...) new(args...; kwargs...)`.\
\
To restrict deprecation to a specific signature, annotate the arguments of `old`. For example,\
\
```julia-repl\
julia> new(x::Int) = x;\
\
julia> new(x::Float64) = 2x;\
\
julia> @deprecate old(x::Int) new(x);\
\
julia> methods(old)\
# 1 method for generic function "old" from Main:\
 [1] old(x::Int64)\
     @ deprecated.jl:94\
```\
\
will define and deprecate a method `old(x::Int)` that mirrors `new(x::Int)` but will not define nor deprecate the method `old(x::Float64)`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/deprecated.jl#L126-L176)\
\
**[`Base.depwarn`](https://docs.julialang.org/en/v1/base/base/#Base.depwarn) — Function**\
\
```julia\
Base.depwarn(msg::String, funcsym::Symbol; force=false)\
```\
\
Print `msg` as a deprecation warning. The symbol `funcsym` should be the name of the calling function, which is used to ensure that the deprecation warning is only printed the first time for each call place. Set `force=true` to force the warning to always be shown, even if Julia was started with `--depwarn=no` (the default).\
\
See also [`@deprecate`](https://docs.julialang.org/en/v1/base/base/#Base.@deprecate).\
\
**Examples**\
\
```julia\
function deprecated_func()\
    Base.depwarn("Don't use `deprecated_func()`!", :deprecated_func)\
\
    1 + 1\
end\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/deprecated.jl#L232-L251)\
\
## [Missing Values](https://docs.julialang.org/en/v1/base/base/#Missing-Values)\
\
**[`Base.Missing`](https://docs.julialang.org/en/v1/base/base/#Base.Missing) — Type**\
\
```julia\
Missing\
```\
\
A type with no fields whose singleton instance [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing) is used to represent missing values.\
\
See also: [`skipmissing`](https://docs.julialang.org/en/v1/base/base/#Base.skipmissing), [`nonmissingtype`](https://docs.julialang.org/en/v1/base/base/#Base.nonmissingtype), [`Nothing`](https://docs.julialang.org/en/v1/base/base/#Core.Nothing).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L1157-L1164)\
\
**[`Base.missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing) — Constant**\
\
```julia\
missing\
```\
\
The singleton instance of type [`Missing`](https://docs.julialang.org/en/v1/base/base/#Base.Missing) representing a missing value.\
\
See also: [`NaN`](https://docs.julialang.org/en/v1/base/numbers/#Base.NaN), [`skipmissing`](https://docs.julialang.org/en/v1/base/base/#Base.skipmissing), [`nonmissingtype`](https://docs.julialang.org/en/v1/base/base/#Base.nonmissingtype).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L1167-L1173)\
\
**[`Base.coalesce`](https://docs.julialang.org/en/v1/base/base/#Base.coalesce) — Function**\
\
```julia\
coalesce(x...)\
```\
\
Return the first value in the arguments which is not equal to [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing), if any. Otherwise return `missing`.\
\
See also [`skipmissing`](https://docs.julialang.org/en/v1/base/base/#Base.skipmissing), [`something`](https://docs.julialang.org/en/v1/base/base/#Base.something), [`@coalesce`](https://docs.julialang.org/en/v1/base/base/#Base.@coalesce).\
\
**Examples**\
\
```julia-repl\
julia> coalesce(missing, 1)\
1\
\
julia> coalesce(1, missing)\
1\
\
julia> coalesce(nothing, 1)  # returns `nothing`\
\
julia> coalesce(missing, missing)\
missing\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/missing.jl#L392-L414)\
\
**[`Base.@coalesce`](https://docs.julialang.org/en/v1/base/base/#Base.@coalesce) — Macro**\
\
```julia\
@coalesce(x...)\
```\
\
Short-circuiting version of [`coalesce`](https://docs.julialang.org/en/v1/base/base/#Base.coalesce).\
\
**Examples**\
\
```julia-repl\
julia> f(x) = (println("f($x)"); missing);\
\
julia> a = 1;\
\
julia> a = @coalesce a f(2) f(3) error("`a` is still missing")\
1\
\
julia> b = missing;\
\
julia> b = @coalesce b f(2) f(3) error("`b` is still missing")\
f(2)\
f(3)\
ERROR: `b` is still missing\
[...]\
```\
\
This macro is available as of Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/missing.jl#L422-L447)\
\
**[`Base.ismissing`](https://docs.julialang.org/en/v1/base/base/#Base.ismissing) — Function**\
\
```julia\
ismissing(x)\
```\
\
Indicate whether `x` is [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing).\
\
See also: [`skipmissing`](https://docs.julialang.org/en/v1/base/base/#Base.skipmissing), [`isnothing`](https://docs.julialang.org/en/v1/base/base/#Base.isnothing), [`isnan`](https://docs.julialang.org/en/v1/base/numbers/#Base.isnan).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L1176-L1182)\
\
**[`Base.skipmissing`](https://docs.julialang.org/en/v1/base/base/#Base.skipmissing) — Function**\
\
```julia\
skipmissing(itr)\
```\
\
Return an iterator over the elements in `itr` skipping [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing) values. The returned object can be indexed using indices of `itr` if the latter is indexable. Indices corresponding to missing values are not valid: they are skipped by [`keys`](https://docs.julialang.org/en/v1/base/collections/#Base.keys) and [`eachindex`](https://docs.julialang.org/en/v1/base/arrays/#Base.eachindex), and a `MissingException` is thrown when trying to use them.\
\
Use [`collect`](https://docs.julialang.org/en/v1/base/collections/#Base.collect-Tuple{Any}) to obtain an `Array` containing the non-`missing` values in `itr`. Note that even if `itr` is a multidimensional array, the result will always be a `Vector` since it is not possible to remove missings while preserving dimensions of the input.\
\
See also [`coalesce`](https://docs.julialang.org/en/v1/base/base/#Base.coalesce), [`ismissing`](https://docs.julialang.org/en/v1/base/base/#Base.ismissing), [`something`](https://docs.julialang.org/en/v1/base/base/#Base.something).\
\
**Examples**\
\
```julia-repl\
julia> x = skipmissing([1, missing, 2])\
skipmissing(Union{Missing, Int64}[1, missing, 2])\
\
julia> sum(x)\
3\
\
julia> x[1]\
1\
\
julia> x[2]\
ERROR: MissingException: the value at index (2,) is missing\
[...]\
\
julia> argmax(x)\
3\
\
julia> collect(keys(x))\
2-element Vector{Int64}:\
 1\
 3\
\
julia> collect(skipmissing([1, missing, 2]))\
2-element Vector{Int64}:\
 1\
 2\
\
julia> collect(skipmissing([1 missing; 2 missing]))\
2-element Vector{Int64}:\
 1\
 2\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/missing.jl#L180-L228)\
\
**[`Base.nonmissingtype`](https://docs.julialang.org/en/v1/base/base/#Base.nonmissingtype) — Function**\
\
```julia\
nonmissingtype(T::Type)\
```\
\
If `T` is a union of types containing `Missing`, return a new type with `Missing` removed.\
\
**Examples**\
\
```julia-repl\
julia> nonmissingtype(Union{Int64,Missing})\
Int64\
\
julia> nonmissingtype(Any)\
Any\
```\
\
This function is exported as of Julia 1.3.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/missing.jl#L21-L38)\
\
## [System](https://docs.julialang.org/en/v1/base/base/#System)\
\
**[`Base.run`](https://docs.julialang.org/en/v1/base/base/#Base.run) — Function**\
\
```julia\
run(command, args...; wait::Bool = true)\
```\
\
Run a command object, constructed with backticks (see the [Running External Programs](https://docs.julialang.org/en/v1/manual/running-external-programs/#Running-External-Programs) section in the manual). Throws an error if anything goes wrong, including the process exiting with a non-zero status (when `wait` is true).\
\
The `args...` allow you to pass through file descriptors to the command, and are ordered like regular unix file descriptors (eg `stdin, stdout, stderr, FD(3), FD(4)...`).\
\
If `wait` is false, the process runs asynchronously. You can later [`wait`](https://docs.julialang.org/en/v1/base/parallel/#Base.wait) for it and check its exit status by calling `success` on the returned process object. If the `command` spawns only a single process, a `Process` object is returned and the exit code can be retrieved via the `exitcode` field; see [`wait`](https://docs.julialang.org/en/v1/base/parallel/#Base.wait) for more details.\
\
When `wait` is false, the process' I/O streams are directed to `devnull`. When `wait` is true, I/O streams are shared with the parent process. Use [`pipeline`](https://docs.julialang.org/en/v1/base/base/#Base.pipeline-Tuple{Any,%20Any,%20Any,%20Vararg{Any}}) to control I/O redirection.\
\
See also: [`Cmd`](https://docs.julialang.org/en/v1/base/base/#Base.Cmd).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L501-L521)\
\
**[`Base.devnull`](https://docs.julialang.org/en/v1/base/base/#Base.devnull) — Constant**\
\
```julia\
devnull\
```\
\
Used in a stream redirect to discard all data written to it. Essentially equivalent to `/dev/null` on Unix or `NUL` on Windows. Usage:\
\
```julia\
run(pipeline(`cat test.txt`, devnull))\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1621-L1630)\
\
**[`Base.success`](https://docs.julialang.org/en/v1/base/base/#Base.success) — Function**\
\
```julia\
success(command)\
```\
\
Run a command object, constructed with backticks (see the [Running External Programs](https://docs.julialang.org/en/v1/manual/running-external-programs/#Running-External-Programs) section in the manual), and tell whether it was successful (exited with a code of 0). An exception is raised if the process cannot be started.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L574-L580)\
\
**[`Base.process_running`](https://docs.julialang.org/en/v1/base/base/#Base.process_running) — Function**\
\
```julia\
process_running(p::Process)\
```\
\
Determine whether a process is currently running.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L671-L675)\
\
**[`Base.process_exited`](https://docs.julialang.org/en/v1/base/base/#Base.process_exited) — Function**\
\
```julia\
process_exited(p::Process)\
```\
\
Determine whether a process has exited.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L680-L684)\
\
**[`Base.kill`](https://docs.julialang.org/en/v1/base/base/#Base.kill-Tuple{Base.Process,%20Integer}) — Method**\
\
```julia\
kill(p::Process, signum=Base.SIGTERM)\
```\
\
Send a signal to a process. The default is to terminate the process. Returns successfully if the process has already exited, but throws an error if killing the process failed for other reasons (e.g. insufficient permissions).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L626-L633)\
\
**[`Base.Sys.set_process_title`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.set_process_title) — Function**\
\
```julia\
Sys.set_process_title(title::AbstractString)\
```\
\
Set the process title. No-op on some operating systems.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L429-L433)\
\
**[`Base.Sys.get_process_title`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.get_process_title) — Function**\
\
```julia\
Sys.get_process_title()\
```\
\
Get the process title. On some systems, will always return an empty string.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L417-L421)\
\
**[`Base.ignorestatus`](https://docs.julialang.org/en/v1/base/base/#Base.ignorestatus) — Function**\
\
```julia\
ignorestatus(command)\
```\
\
Mark a command object so that running it will not throw an error if the result code is non-zero.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L241-L245)\
\
**[`Base.detach`](https://docs.julialang.org/en/v1/base/base/#Base.detach) — Function**\
\
```julia\
detach(command)\
```\
\
Mark a command object so that it will be run in a new process group, allowing it to outlive the julia process, and not have Ctrl-C interrupts passed to it.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L252-L256)\
\
**[`Base.Cmd`](https://docs.julialang.org/en/v1/base/base/#Base.Cmd) — Type**\
\
```julia\
Cmd(cmd::Cmd; ignorestatus, detach, windows_verbatim, windows_hide, env, dir, uid, gid)\
Cmd(exec::Vector{String})\
```\
\
Construct a new `Cmd` object, representing an external program and arguments, from `cmd`, while changing the settings of the optional keyword arguments:\
\
- `ignorestatus::Bool`: If `true` (defaults to `false`), then the `Cmd` will not throw an error if the return code is nonzero.\
- `detach::Bool`: If `true` (defaults to `false`), then the `Cmd` will be run in a new process group, allowing it to outlive the `julia` process and not have Ctrl-C passed to it.\
- `windows_verbatim::Bool`: If `true` (defaults to `false`), then on Windows the `Cmd` will send a command-line string to the process with no quoting or escaping of arguments, even arguments containing spaces. (On Windows, arguments are sent to a program as a single "command-line" string, and programs are responsible for parsing it into arguments. By default, empty arguments and arguments with spaces or tabs are quoted with double quotes `"` in the command line, and `\` or `"` are preceded by backslashes. `windows_verbatim=true` is useful for launching programs that parse their command line in nonstandard ways.) Has no effect on non-Windows systems.\
- `windows_hide::Bool`: If `true` (defaults to `false`), then on Windows no new console window is displayed when the `Cmd` is executed. This has no effect if a console is already open or on non-Windows systems.\
- `env`: Set environment variables to use when running the `Cmd`. `env` is either a dictionary mapping strings to strings, an array of strings of the form `"var=val"`, an array or tuple of `"var"=>val` pairs. In order to modify (rather than replace) the existing environment, initialize `env` with `copy(ENV)` and then set `env["var"]=val` as desired. To add to an environment block within a `Cmd` object without replacing all elements, use [`addenv()`](https://docs.julialang.org/en/v1/base/base/#Base.addenv) which will return a `Cmd` object with the updated environment.\
- `dir::AbstractString`: Specify a working directory for the command (instead of the current directory).\
- `uid::Union{Nothing,UInt32}`: Set the user ID for the process (Unix only).\
- `gid::Union{Nothing,UInt32}`: Set the group ID for the process (Unix only).\
\
For any keywords that are not specified, the current settings from `cmd` are used.\
\
Note that the `Cmd(exec)` constructor does not create a copy of `exec`. Any subsequent changes to `exec` will be reflected in the `Cmd` object.\
\
The most common way to construct a `Cmd` object is with command literals (backticks), e.g.\
\
```julia\
`ls -l`\
```\
\
This can then be passed to the `Cmd` constructor to modify its settings, e.g.\
\
```julia\
Cmd(`echo "Hello world"`, ignorestatus=true, detach=false)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L51-L96)\
\
**[`Base.setenv`](https://docs.julialang.org/en/v1/base/base/#Base.setenv) — Function**\
\
```julia\
setenv(command::Cmd, env; dir)\
```\
\
Set environment variables to use when running the given `command`. `env` is either a dictionary mapping strings to strings, an array of strings of the form `"var=val"`, or zero or more `"var"=>val` pair arguments. In order to modify (rather than replace) the existing environment, create `env` through `copy(ENV)` and then setting `env["var"]=val` as desired, or use [`addenv`](https://docs.julialang.org/en/v1/base/base/#Base.addenv).\
\
The `dir` keyword argument can be used to specify a working directory for the command. `dir` defaults to the currently set `dir` for `command` (which is the current working directory if not specified already).\
\
See also [`Cmd`](https://docs.julialang.org/en/v1/base/base/#Base.Cmd), [`addenv`](https://docs.julialang.org/en/v1/base/base/#Base.addenv), [`ENV`](https://docs.julialang.org/en/v1/base/base/#Base.ENV), [`pwd`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.pwd).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L277-L291)\
\
**[`Base.addenv`](https://docs.julialang.org/en/v1/base/base/#Base.addenv) — Function**\
\
```julia\
addenv(command::Cmd, env...; inherit::Bool = true)\
```\
\
Merge new environment mappings into the given [`Cmd`](https://docs.julialang.org/en/v1/base/base/#Base.Cmd) object, returning a new `Cmd` object. Duplicate keys are replaced. If `command` does not contain any environment values set already, it inherits the current environment at time of `addenv()` call if `inherit` is `true`. Keys with value `nothing` are deleted from the env.\
\
See also [`Cmd`](https://docs.julialang.org/en/v1/base/base/#Base.Cmd), [`setenv`](https://docs.julialang.org/en/v1/base/base/#Base.setenv), [`ENV`](https://docs.julialang.org/en/v1/base/base/#Base.ENV).\
\
This function requires Julia 1.6 or later.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L306-L318)\
\
**[`Base.withenv`](https://docs.julialang.org/en/v1/base/base/#Base.withenv) — Function**\
\
```julia\
withenv(f, kv::Pair...)\
```\
\
Execute `f` in an environment that is temporarily modified (not replaced as in `setenv`) by zero or more `"var"=>val` arguments `kv`. `withenv` is generally used via the `withenv(kv...) do ... end` syntax. A value of `nothing` can be used to temporarily unset an environment variable (if it is set). When `withenv` returns, the original environment has been restored.\
\
Changing the environment is not thread-safe. For running external commands with a different environment from the parent process, prefer using [`addenv`](https://docs.julialang.org/en/v1/base/base/#Base.addenv) over `withenv`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/env.jl#L254-L266)\
\
**[`Base.shell_escape`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape) — Function**\
\
```julia\
shell_escape(args::Union{Cmd,AbstractString...}; special::AbstractString="")\
```\
\
The unexported `shell_escape` function is the inverse of the unexported [`Base.shell_split()`](https://docs.julialang.org/en/v1/base/base/#Base.shell_split) function: it takes a string or command object and escapes any special characters in such a way that calling [`Base.shell_split()`](https://docs.julialang.org/en/v1/base/base/#Base.shell_split) on it would give back the array of words in the original command. The `special` keyword argument controls what characters in addition to whitespace, backslashes, quotes and dollar signs are considered to be special (default: none).\
\
**Examples**\
\
```julia-repl\
julia> Base.shell_escape("cat", "/foo/bar baz", "&&", "echo", "done")\
"cat '/foo/bar baz' && echo done"\
\
julia> Base.shell_escape("echo", "this", "&&", "that")\
"echo this && that"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/shell.jl#L219-L236)\
\
**[`Base.shell_split`](https://docs.julialang.org/en/v1/base/base/#Base.shell_split) — Function**\
\
```julia\
shell_split(command::AbstractString)\
```\
\
Split a shell command string into its individual components.\
\
**Examples**\
\
```julia-repl\
julia> Base.shell_split("git commit -m 'Initial commit'")\
4-element Vector{String}:\
 "git"\
 "commit"\
 "-m"\
 "Initial commit"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/shell.jl#L155-L169)\
\
**[`Base.shell_escape_posixly`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape_posixly) — Function**\
\
```julia\
shell_escape_posixly(args::Union{Cmd,AbstractString...})\
```\
\
The unexported `shell_escape_posixly` function takes a string or command object and escapes any special characters in such a way that it is safe to pass it as an argument to a posix shell.\
\
See also: [`Base.shell_escape()`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape)\
\
**Examples**\
\
```julia-repl\
julia> Base.shell_escape_posixly("cat", "/foo/bar baz", "&&", "echo", "done")\
"cat '/foo/bar baz' '&&' echo done"\
\
julia> Base.shell_escape_posixly("echo", "this", "&&", "that")\
"echo this '&&' that"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/shell.jl#L286-L303)\
\
**[`Base.shell_escape_csh`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape_csh) — Function**\
\
```julia\
shell_escape_csh(args::Union{Cmd,AbstractString...})\
shell_escape_csh(io::IO, args::Union{Cmd,AbstractString...})\
```\
\
This function quotes any metacharacters in the string arguments such that the string returned can be inserted into a command-line for interpretation by the Unix C shell (csh, tcsh), where each string argument will form one word.\
\
In contrast to a POSIX shell, csh does not support the use of the backslash as a general escape character in double-quoted strings. Therefore, this function wraps strings that might contain metacharacters in single quotes, except for parts that contain single quotes, which it wraps in double quotes instead. It switches between these types of quotes as needed. Linefeed characters are escaped with a backslash.\
\
This function should also work for a POSIX shell, except if the input string contains a linefeed (`"\n"`) character.\
\
See also: [`Base.shell_escape_posixly()`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape_posixly)\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/shell.jl#L307-L328)\
\
**[`Base.shell_escape_wincmd`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape_wincmd) — Function**\
\
```julia\
shell_escape_wincmd(s::AbstractString)\
shell_escape_wincmd(io::IO, s::AbstractString)\
```\
\
The unexported `shell_escape_wincmd` function escapes Windows `cmd.exe` shell meta characters. It escapes `()!^<>&|` by placing a `^` in front. An `@` is only escaped at the start of the string. Pairs of `"` characters and the strings they enclose are passed through unescaped. Any remaining `"` is escaped with `^` to ensure that the number of unescaped `"` characters in the result remains even.\
\
Since `cmd.exe` substitutes variable references (like `%USER%`) *before* processing the escape characters `^` and `"`, this function makes no attempt to escape the percent sign (`%`), the presence of `%` in the input may cause severe breakage, depending on where the result is used.\
\
Input strings with ASCII control characters that cannot be escaped (NUL, CR, LF) will cause an `ArgumentError` exception.\
\
The result is safe to pass as an argument to a command call being processed by `CMD.exe /S /C " ... "` (with surrounding double-quote pair) and will be received verbatim by the target application if the input does not contain `%` (else this function will fail with an ArgumentError). The presence of `%` in the input string may result in command injection vulnerabilities and may invalidate any claim of suitability of the output of this function for use as an argument to cmd (due to the ordering described above), so use caution when assembling a string from various sources.\
\
This function may be useful in concert with the `windows_verbatim` flag to [`Cmd`](https://docs.julialang.org/en/v1/base/base/#Base.Cmd) when constructing process pipelines.\
\
```julia\
wincmd(c::String) =\
   run(Cmd(Cmd(["cmd.exe", "/s /c \" $c \""]);\
           windows_verbatim=true))\
wincmd_echo(s::String) =\
   wincmd("echo " * Base.shell_escape_wincmd(s))\
wincmd_echo("hello $(ENV["USERNAME"]) & the \"whole\" world! (=^I^=)")\
```\
\
But take note that if the input string `s` contains a `%`, the argument list and echo'ed text may get corrupted, resulting in arbitrary command execution. The argument can alternatively be passed as an environment variable, which avoids the problem with `%` and the need for the `windows_verbatim` flag:\
\
```julia\
cmdargs = Base.shell_escape_wincmd("Passing args with %cmdargs% works 100%!")\
run(setenv(`cmd /C echo %cmdargs%`, "cmdargs" => cmdargs))\
```\
\
The argument parsing done by CMD when calling batch files (either inside `.bat` files or as arguments to them) is not fully compatible with the output of this function. In particular, the processing of `%` is different.\
\
Due to a peculiar behavior of the CMD parser/interpreter, each command after a literal `|` character (indicating a command pipeline) must have `shell_escape_wincmd` applied twice since it will be parsed twice by CMD. This implies ENV variables would also be expanded twice! For example:\
\
```julia\
to_print = "All for 1 & 1 for all!"\
to_print_esc = Base.shell_escape_wincmd(Base.shell_escape_wincmd(to_print))\
run(Cmd(Cmd(["cmd", "/S /C \" break | echo $(to_print_esc) \""]), windows_verbatim=true))\
```\
\
With an I/O stream parameter `io`, the result will be written there, rather than returned as a string.\
\
See also [`Base.escape_microsoft_c_args()`](https://docs.julialang.org/en/v1/base/base/#Base.escape_microsoft_c_args), [`Base.shell_escape_posixly()`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape_posixly).\
\
**Examples**\
\
```julia-repl\
julia> Base.shell_escape_wincmd("a^\"^o\"^u\"")\
"a^^\"^o\"^^u^\""\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/shell.jl#L355-L432)\
\
**[`Base.escape_microsoft_c_args`](https://docs.julialang.org/en/v1/base/base/#Base.escape_microsoft_c_args) — Function**\
\
```julia\
escape_microsoft_c_args(args::Union{Cmd,AbstractString...})\
escape_microsoft_c_args(io::IO, args::Union{Cmd,AbstractString...})\
```\
\
Convert a collection of string arguments into a string that can be passed to many Windows command-line applications.\
\
Microsoft Windows passes the entire command line as a single string to the application (unlike POSIX systems, where the shell splits the command line into a list of arguments). Many Windows API applications (including julia.exe), use the conventions of the [Microsoft C/C++ runtime](https://docs.microsoft.com/en-us/cpp/c-language/parsing-c-command-line-arguments) to split that command line into a list of strings.\
\
This function implements an inverse for a parser compatible with these rules. It joins command-line arguments to be passed to a Windows C/C++/Julia application into a command line, escaping or quoting the meta characters space, TAB, double quote and backslash where needed.\
\
See also [`Base.shell_escape_wincmd()`](https://docs.julialang.org/en/v1/base/base/#Base.shell_escape_wincmd), [`Base.escape_raw_string()`](https://docs.julialang.org/en/v1/base/strings/#Base.escape_raw_string).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/shell.jl#L460-L480)\
\
**[`Base.setcpuaffinity`](https://docs.julialang.org/en/v1/base/base/#Base.setcpuaffinity) — Function**\
\
```julia\
setcpuaffinity(original_command::Cmd, cpus) -> command::Cmd\
```\
\
Set the CPU affinity of the `command` by a list of CPU IDs (1-based) `cpus`. Passing `cpus = nothing` means to unset the CPU affinity if the `original_command` has any.\
\
This function is supported only in Linux and Windows. It is not supported in macOS because libuv does not support affinity setting.\
\
This function requires at least Julia 1.8.\
\
**Examples**\
\
In Linux, the `taskset` command line program can be used to see how `setcpuaffinity` works.\
\
```julia\
julia> run(setcpuaffinity(`sh -c 'taskset -p $$'`, [1, 2, 5]));\
pid 2273's current affinity mask: 13\
```\
\
Note that the mask value `13` reflects that the first, second, and the fifth bits (counting from the least significant position) are turned on:\
\
```julia\
julia> 0b010011\
0x13\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L348-L376)\
\
**[`Base.pipeline`](https://docs.julialang.org/en/v1/base/base/#Base.pipeline-Tuple{Any,%20Any,%20Any,%20Vararg{Any}}) — Method**\
\
```julia\
pipeline(from, to, ...)\
```\
\
Create a pipeline from a data source to a destination. The source and destination can be commands, I/O streams, strings, or results of other `pipeline` calls. At least one argument must be a command. Strings refer to filenames. When called with more than two arguments, they are chained together from left to right. For example, `pipeline(a,b,c)` is equivalent to `pipeline(pipeline(a,b),c)`. This provides a more concise way to specify multi-stage pipelines.\
\
**Examples**:\
\
```julia\
run(pipeline(`ls`, `grep xyz`))\
run(pipeline(`ls`, "out.txt"))\
run(pipeline("out.txt", `grep xyz`))\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L492-L509)\
\
**[`Base.pipeline`](https://docs.julialang.org/en/v1/base/base/#Base.pipeline-Tuple{Base.AbstractCmd}) — Method**\
\
```julia\
pipeline(command; stdin, stdout, stderr, append=false)\
```\
\
Redirect I/O to or from the given `command`. Keyword arguments specify which of the command's streams should be redirected. `append` controls whether file output appends to the file. This is a more general version of the 2-argument `pipeline` function. `pipeline(from, to)` is equivalent to `pipeline(from, stdout=to)` when `from` is a command, and to `pipeline(to, stdin=from)` when `from` is another kind of data source.\
\
**Examples**:\
\
```julia\
run(pipeline(`dothings`, stdout="out.txt", stderr="errs.txt"))\
run(pipeline(`update`, stdout="log.txt", append=true))\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/cmd.jl#L445-L460)\
\
**[`Base.Libc.gethostname`](https://docs.julialang.org/en/v1/base/base/#Base.Libc.gethostname) — Function**\
\
```julia\
gethostname()::String\
```\
\
Get the local machine's host name.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/libc.jl#L308-L312)\
\
**[`Base.Libc.getpid`](https://docs.julialang.org/en/v1/base/base/#Base.Libc.getpid) — Function**\
\
```julia\
getpid()::Int32\
```\
\
Get Julia's process ID.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/libc.jl#L299-L303)\
\
```julia\
getpid(process)::Int32\
```\
\
Get the child process ID, if it still exists.\
\
This function requires at least Julia 1.1.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L649-L656)\
\
**[`Base.Libc.time`](https://docs.julialang.org/en/v1/base/base/#Base.Libc.time-Tuple{}) — Method**\
\
```julia\
time()::Float64\
```\
\
Get the system time in seconds since the epoch, with fairly high (typically, microsecond) resolution.\
\
See also [`time_ns`](https://docs.julialang.org/en/v1/base/base/#Base.time_ns).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/libc.jl#L288-L294)\
\
**[`Base.time_ns`](https://docs.julialang.org/en/v1/base/base/#Base.time_ns) — Function**\
\
```julia\
time_ns()::UInt64\
```\
\
Get the time in nanoseconds relative to some machine-specific arbitrary time in the past. The primary use is for measuring elapsed times during program execution. The return value is guaranteed to be monotonic (mod 2⁶⁴) while the system is running, and is unaffected by clock drift or changes to local calendar time, but it may change arbitrarily across system reboots or suspensions.\
\
(Although the returned time is always in nanoseconds, the timing resolution is platform-dependent.)\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/Base_compiler.jl#L188-L197)\
\
**[`Base.@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time) — Macro**\
\
```julia\
@time expr\
@time "description" expr\
```\
\
A macro to execute an expression, printing the time it took to execute, the number of allocations, and the total number of bytes its execution caused to be allocated, before returning the value of the expression. Any time spent garbage collecting (gc), compiling new code, or recompiling invalidated code is shown as a percentage. Any lock conflicts where a [`ReentrantLock`](https://docs.julialang.org/en/v1/base/parallel/#Base.ReentrantLock) had to wait are shown as a count.\
\
Optionally provide a description string to print before the time report.\
\
In some cases the system will look inside the `@time` expression and compile some of the called code before execution of the top-level expression begins. When that happens, some compilation time will not be counted. To include this time you can run `@time @eval ...`.\
\
See also [`@showtime`](https://docs.julialang.org/en/v1/base/base/#Base.@showtime), [`@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev), [`@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed), [`@elapsed`](https://docs.julialang.org/en/v1/base/base/#Base.@elapsed), [`@allocated`](https://docs.julialang.org/en/v1/base/base/#Base.@allocated), and [`@allocations`](https://docs.julialang.org/en/v1/base/base/#Base.@allocations).\
\
For more serious benchmarking, consider the `@btime` macro from the BenchmarkTools.jl package which among other things evaluates the function multiple times in order to reduce noise.\
\
The option to add a description was introduced in Julia 1.8.\
\
Recompilation time being shown separately from compilation time was introduced in Julia 1.8\
\
The reporting of any lock conflicts was added in Julia 1.11.\
\
```julia-repl\
julia> x = rand(10,10);\
\
julia> @time x * x;\
  0.606588 seconds (2.19 M allocations: 116.555 MiB, 3.75% gc time, 99.94% compilation time)\
\
julia> @time x * x;\
  0.000009 seconds (1 allocation: 896 bytes)\
\
julia> @time begin\
           sleep(0.3)\
           1+1\
       end\
  0.301395 seconds (8 allocations: 336 bytes)\
2\
\
julia> @time "A one second sleep" sleep(1)\
A one second sleep: 1.005750 seconds (5 allocations: 144 bytes)\
\
julia> for loop in 1:3\
            @time loop sleep(1)\
        end\
1: 1.006760 seconds (5 allocations: 144 bytes)\
2: 1.001263 seconds (5 allocations: 144 bytes)\
3: 1.003676 seconds (5 allocations: 144 bytes)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L294-L352)\
\
**[`Base.@showtime`](https://docs.julialang.org/en/v1/base/base/#Base.@showtime) — Macro**\
\
```julia\
@showtime expr\
```\
\
Like `@time` but also prints the expression being evaluated for reference.\
\
This macro was added in Julia 1.8.\
\
See also [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time).\
\
```julia-repl\
julia> @showtime sleep(1)\
sleep(1): 1.002164 seconds (4 allocations: 128 bytes)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L368-L382)\
\
**[`Base.@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev) — Macro**\
\
```julia\
@timev expr\
@timev "description" expr\
```\
\
This is a verbose version of the `@time` macro. It first prints the same information as `@time`, then any non-zero memory allocation counters, and then returns the value of the expression.\
\
Optionally provide a description string to print before the time report.\
\
The option to add a description was introduced in Julia 1.8.\
\
See also [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time), [`@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed), [`@elapsed`](https://docs.julialang.org/en/v1/base/base/#Base.@elapsed), [`@allocated`](https://docs.julialang.org/en/v1/base/base/#Base.@allocated), and [`@allocations`](https://docs.julialang.org/en/v1/base/base/#Base.@allocations).\
\
```julia-repl\
julia> x = rand(10,10);\
\
julia> @timev x * x;\
  0.546770 seconds (2.20 M allocations: 116.632 MiB, 4.23% gc time, 99.94% compilation time)\
elapsed time (ns): 546769547\
gc time (ns):      23115606\
bytes allocated:   122297811\
pool allocs:       2197930\
non-pool GC allocs:1327\
malloc() calls:    36\
realloc() calls:   5\
GC pauses:         3\
\
julia> @timev x * x;\
  0.000010 seconds (1 allocation: 896 bytes)\
elapsed time (ns): 9848\
bytes allocated:   896\
pool allocs:       1\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L389-L425)\
\
**[`Base.@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed) — Macro**\
\
```julia\
@timed\
```\
\
A macro to execute an expression, and return the value of the expression, elapsed time in seconds, total bytes allocated, garbage collection time, an object with various memory allocation counters, compilation time in seconds, and recompilation time in seconds. Any lock conflicts where a [`ReentrantLock`](https://docs.julialang.org/en/v1/base/parallel/#Base.ReentrantLock) had to wait are shown as a count.\
\
In some cases the system will look inside the `@timed` expression and compile some of the called code before execution of the top-level expression begins. When that happens, some compilation time will not be counted. To include this time you can run `@timed @eval ...`.\
\
See also [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time), [`@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev), [`@elapsed`](https://docs.julialang.org/en/v1/base/base/#Base.@elapsed), [`@allocated`](https://docs.julialang.org/en/v1/base/base/#Base.@allocated), [`@allocations`](https://docs.julialang.org/en/v1/base/base/#Base.@allocations), and [`@lock_conflicts`](https://docs.julialang.org/en/v1/base/base/#Base.@lock_conflicts).\
\
```julia-repl\
julia> stats = @timed rand(10^6);\
\
julia> stats.time\
0.006634834\
\
julia> stats.bytes\
8000256\
\
julia> stats.gctime\
0.0055765\
\
julia> propertynames(stats.gcstats)\
(:allocd, :malloc, :realloc, :poolalloc, :bigalloc, :freecall, :total_time, :pause, :full_sweep)\
\
julia> stats.gcstats.total_time\
5576500\
\
julia> stats.compile_time\
0.0\
\
julia> stats.recompile_time\
0.0\
```\
\
The return type of this macro was changed from `Tuple` to `NamedTuple` in Julia 1.5.\
\
The `lock_conflicts`, `compile_time`, and `recompile_time` fields were added in Julia 1.11.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L643-L689)\
\
**[`Base.@elapsed`](https://docs.julialang.org/en/v1/base/base/#Base.@elapsed) — Macro**\
\
```julia\
@elapsed\
```\
\
A macro to evaluate an expression, discarding the resulting value, instead returning the number of seconds it took to execute as a floating-point number.\
\
In some cases the system will look inside the `@elapsed` expression and compile some of the called code before execution of the top-level expression begins. When that happens, some compilation time will not be counted. To include this time you can run `@elapsed @eval ...`.\
\
See also [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time), [`@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev), [`@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed), [`@allocated`](https://docs.julialang.org/en/v1/base/base/#Base.@allocated), and [`@allocations`](https://docs.julialang.org/en/v1/base/base/#Base.@allocations).\
\
```julia-repl\
julia> @elapsed sleep(0.3)\
0.301391426\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L441-L458)\
\
**[`Base.@allocated`](https://docs.julialang.org/en/v1/base/base/#Base.@allocated) — Macro**\
\
```julia\
@allocated\
```\
\
A macro to evaluate an expression, discarding the resulting value, instead returning the total number of bytes allocated during evaluation of the expression.\
\
If the expression is a function call, an effort is made to measure only allocations from the argument expressions and during the function, excluding any overhead from calling it and not performing constant propagation with the provided argument values. If you want to include those effects, i.e. measuring the call site as well, use the syntax `@allocated (()->f(1))()`.\
\
It is recommended to measure function calls with only simple argument expressions, e.g. `x = []; @allocated f(x)` instead of `@allocated f([])` to clarify that only `f` is being measured.\
\
For more complex expressions, the code is simply run in place and therefore may see allocations due to the surrounding context. For example it is possible for `@allocated f(1)` and `@allocated x = f(1)` to give different results.\
\
See also [`@allocations`](https://docs.julialang.org/en/v1/base/base/#Base.@allocations), [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time), [`@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev), [`@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed), and [`@elapsed`](https://docs.julialang.org/en/v1/base/base/#Base.@elapsed).\
\
```julia-repl\
julia> @allocated rand(10^6)\
8000080\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L552-L579)\
\
**[`Base.@allocations`](https://docs.julialang.org/en/v1/base/base/#Base.@allocations) — Macro**\
\
```julia\
@allocations\
```\
\
A macro to evaluate an expression, discard the resulting value, and instead return the total number of allocations during evaluation of the expression.\
\
See also [`@allocated`](https://docs.julialang.org/en/v1/base/base/#Base.@allocated), [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time), [`@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev), [`@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed), and [`@elapsed`](https://docs.julialang.org/en/v1/base/base/#Base.@elapsed).\
\
```julia-repl\
julia> @allocations rand(10^6)\
2\
```\
\
This macro was added in Julia 1.9.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L584-L600)\
\
**[`Base.@lock_conflicts`](https://docs.julialang.org/en/v1/base/base/#Base.@lock_conflicts) — Macro**\
\
```julia\
@lock_conflicts\
```\
\
A macro to evaluate an expression, discard the resulting value, and instead return the total number of lock conflicts during evaluation, where a lock attempt on a [`ReentrantLock`](https://docs.julialang.org/en/v1/base/parallel/#Base.ReentrantLock) resulted in a wait because the lock was already held.\
\
See also [`@time`](https://docs.julialang.org/en/v1/base/base/#Base.@time), [`@timev`](https://docs.julialang.org/en/v1/base/base/#Base.@timev) and [`@timed`](https://docs.julialang.org/en/v1/base/base/#Base.@timed).\
\
```julia-repl\
julia> @lock_conflicts begin\
    l = ReentrantLock()\
    Threads.@threads for i in 1:Threads.nthreads()\
        lock(l) do\
        sleep(1)\
        end\
    end\
end\
5\
```\
\
This macro was added in Julia 1.11.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L606-L629)\
\
**[`Base.TRACE_EVAL`](https://docs.julialang.org/en/v1/base/base/#Base.TRACE_EVAL) — Constant**\
\
```julia\
Base.TRACE_EVAL\
```\
\
Global control for expression tracing during top-level evaluation. This setting takes priority over the `--trace-eval` command-line option.\
\
Set to:\
\
- `nothing` - use the command-line `--trace-eval` setting (default)\
- `:no` - disable expression tracing\
- `:loc` - show only location information during evaluation\
- `:full` - show full expressions being evaluated\
\
**Examples**\
\
```julia\
# Enable full expression tracing\
Base.TRACE_EVAL = :full\
\
# Show only locations\
Base.TRACE_EVAL = :loc\
\
# Disable tracing (overrides command-line setting)\
Base.TRACE_EVAL = :no\
\
# Reset to use command-line setting\
Base.TRACE_EVAL = nothing\
```\
\
See also: [Command-line Interface](https://docs.julialang.org/en/v1/manual/command-line-interface/#cli) for the `--trace-eval` option.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L2461-L2489)\
\
**[`Base.EnvDict`](https://docs.julialang.org/en/v1/base/base/#Base.EnvDict) — Type**\
\
```julia\
EnvDict()::EnvDict\
```\
\
A singleton of this type provides a hash table interface to environment variables.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/env.jl#L82-L86)\
\
**[`Base.ENV`](https://docs.julialang.org/en/v1/base/base/#Base.ENV) — Constant**\
\
```julia\
ENV\
```\
\
Reference to the singleton `EnvDict`, providing a dictionary interface to system environment variables.\
\
(On Windows, system environment variables are case-insensitive, and `ENV` correspondingly converts all keys to uppercase for display, iteration, and copying. Portable code should not rely on the ability to distinguish variables by case, and should beware that setting an ostensibly lowercase variable may result in an uppercase `ENV` key.)\
\
Mutating the environment is not thread-safe.\
\
**Examples**\
\
```julia-repl\
julia> ENV\
Base.EnvDict with "50" entries:\
  "SECURITYSESSIONID"            => "123"\
  "USER"                         => "username"\
  "MallocNanoZone"               => "0"\
  ⋮                              => ⋮\
\
julia> ENV["JULIA_EDITOR"] = "vim"\
"vim"\
\
julia> ENV["JULIA_EDITOR"]\
"vim"\
```\
\
See also: [`withenv`](https://docs.julialang.org/en/v1/base/base/#Base.withenv), [`addenv`](https://docs.julialang.org/en/v1/base/base/#Base.addenv).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/env.jl#L89-L120)\
\
**[`Base.Sys.STDLIB`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.STDLIB) — Constant**\
\
```julia\
Sys.STDLIB::String\
```\
\
A string containing the full path to the directory containing the `stdlib` packages.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L54-L58)\
\
**[`Base.Sys.isunix`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isunix) — Function**\
\
```julia\
Sys.isunix([os])\
```\
\
Predicate for testing if the OS provides a Unix-like interface. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L449-L454)\
\
**[`Base.Sys.isapple`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isapple) — Function**\
\
```julia\
Sys.isapple([os])\
```\
\
Predicate for testing if the OS is a derivative of Apple Macintosh OS X or Darwin. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L556-L561)\
\
**[`Base.Sys.islinux`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.islinux) — Function**\
\
```julia\
Sys.islinux([os])\
```\
\
Predicate for testing if the OS is a derivative of Linux. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L471-L476)\
\
**[`Base.Sys.isbsd`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isbsd) — Function**\
\
```julia\
Sys.isbsd([os])\
```\
\
Predicate for testing if the OS is a derivative of BSD. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
The Darwin kernel descends from BSD, which means that `Sys.isbsd()` is `true` on macOS systems. To exclude macOS from a predicate, use `Sys.isbsd() && !Sys.isapple()`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L479-L489)\
\
**[`Base.Sys.isfreebsd`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isfreebsd) — Function**\
\
```julia\
Sys.isfreebsd([os])\
```\
\
Predicate for testing if the OS is a derivative of FreeBSD. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
Not to be confused with `Sys.isbsd()`, which is `true` on FreeBSD but also on other BSD-based systems. `Sys.isfreebsd()` refers only to FreeBSD.\
\
This function requires at least Julia 1.1.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L492-L503)\
\
**[`Base.Sys.isopenbsd`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isopenbsd) — Function**\
\
```julia\
Sys.isopenbsd([os])\
```\
\
Predicate for testing if the OS is a derivative of OpenBSD. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
Not to be confused with `Sys.isbsd()`, which is `true` on OpenBSD but also on other BSD-based systems. `Sys.isopenbsd()` refers only to OpenBSD.\
\
This function requires at least Julia 1.1.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L506-L517)\
\
**[`Base.Sys.isnetbsd`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isnetbsd) — Function**\
\
```julia\
Sys.isnetbsd([os])\
```\
\
Predicate for testing if the OS is a derivative of NetBSD. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
Not to be confused with `Sys.isbsd()`, which is `true` on NetBSD but also on other BSD-based systems. `Sys.isnetbsd()` refers only to NetBSD.\
\
This function requires at least Julia 1.1.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L520-L531)\
\
**[`Base.Sys.isdragonfly`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isdragonfly) — Function**\
\
```julia\
Sys.isdragonfly([os])\
```\
\
Predicate for testing if the OS is a derivative of DragonFly BSD. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
Not to be confused with `Sys.isbsd()`, which is `true` on DragonFly but also on other BSD-based systems. `Sys.isdragonfly()` refers only to DragonFly.\
\
This function requires at least Julia 1.1.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L534-L545)\
\
**[`Base.Sys.iswindows`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.iswindows) — Function**\
\
```julia\
Sys.iswindows([os])\
```\
\
Predicate for testing if the OS is a derivative of Microsoft Windows NT. See documentation in [Handling Operating System Variation](https://docs.julialang.org/en/v1/manual/handling-operating-system-variation/#Handling-Operating-System-Variation).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L548-L553)\
\
**[`Base.Sys.windows_version`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.windows_version) — Function**\
\
```julia\
Sys.windows_version()\
```\
\
Return the version number for the Windows NT Kernel as a `VersionNumber`, i.e. `v"major.minor.build"`, or `v"0.0.0"` if this is not running on Windows.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L609-L614)\
\
**[`Base.Sys.free_memory`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.free_memory) — Function**\
\
```julia\
Sys.free_memory()\
```\
\
Get the total free memory in RAM in bytes.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L393-L397)\
\
**[`Base.Sys.total_memory`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.total_memory) — Function**\
\
```julia\
Sys.total_memory()\
```\
\
Get the total memory in RAM (including that which is currently used) in bytes. This amount may be constrained, e.g., by Linux control groups. For the unconstrained amount, see `Sys.total_physical_memory()`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L400-L406)\
\
**[`Base.Sys.free_physical_memory`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.free_physical_memory) — Function**\
\
```julia\
Sys.free_physical_memory()\
```\
\
Get the free memory of the system in bytes. The entire amount may not be available to the current process; use `Sys.free_memory()` for the actually available amount.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L377-L382)\
\
**[`Base.Sys.total_physical_memory`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.total_physical_memory) — Function**\
\
```julia\
Sys.total_physical_memory()\
```\
\
Get the total memory in RAM (including that which is currently used) in bytes. The entire amount may not be available to the current process; see `Sys.total_memory()`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L385-L390)\
\
**[`Base.Sys.uptime`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.uptime) — Function**\
\
```julia\
Sys.uptime()\
```\
\
Gets the current system uptime in seconds.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L354-L358)\
\
**[`Base.Sys.sysimage_target`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.sysimage_target) — Function**\
\
```julia\
Sys.sysimage_target()\
```\
\
Return the CPU target string that was used to build the current system image.\
\
This function returns the original CPU target specification that was passed to Julia when the system image was compiled. This can be useful for reproducing the same system image or for understanding what CPU features were enabled during compilation.\
\
If the system image was built with the default settings this will return `"native"`.\
\
See also [`JULIA_CPU_TARGET`](https://docs.julialang.org/en/v1/manual/environment-variables/#JULIA_CPU_TARGET).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L337-L349)\
\
**[`Base.Sys.isjsvm`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isjsvm) — Function**\
\
```julia\
Sys.isjsvm([os])\
```\
\
Predicate for testing if Julia is running in a JavaScript VM (JSVM), including e.g. a WebAssembly JavaScript embedding in a web browser.\
\
This function requires at least Julia 1.2.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L564-L572)\
\
**[`Base.Sys.loadavg`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.loadavg) — Function**\
\
```julia\
Sys.loadavg()\
```\
\
Get the load average. See: https://en.wikipedia.org/wiki/Load_(computing).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L366-L370)\
\
**[`Base.Sys.isexecutable`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isexecutable) — Function**\
\
```julia\
isexecutable(path::String)\
```\
\
Return `true` if the given `path` has executable permissions.\
\
This permission may change before the user executes `path`, so it is recommended to execute the file and handle the error if that fails, rather than calling `isexecutable` first.\
\
Prior to Julia 1.6, this did not correctly interrogate filesystem ACLs on Windows, therefore it would return `true` for any file. From Julia 1.6 on, it correctly determines whether the file is marked as executable or not.\
\
See also [`ispath`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.ispath), [`isreadable`](https://docs.julialang.org/en/v1/base/io-network/#Base.isreadable), [`iswritable`](https://docs.julialang.org/en/v1/base/io-network/#Base.iswritable).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/filesystem.jl#L369-L386)\
\
**[`Base.Sys.isreadable`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.isreadable) — Function**\
\
```julia\
isreadable(io)::Bool\
```\
\
Return `false` if the specified IO object is not readable.\
\
**Examples**\
\
```julia-repl\
julia> open("myfile.txt", "w") do io\
           print(io, "Hello world!");\
           isreadable(io)\
       end\
false\
\
julia> open("myfile.txt", "r") do io\
           isreadable(io)\
       end\
true\
\
julia> rm("myfile.txt")\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/io.jl#L155-L175)\
\
```julia\
isreadable(path::String)\
```\
\
Return `true` if the access permissions for the given `path` permitted reading by the current user.\
\
This permission may change before the user calls `open`, so it is recommended to just call `open` alone and handle the error if that fails, rather than calling `isreadable` first.\
\
Currently this function does not correctly interrogate filesystem ACLs on Windows, therefore it can return wrong results.\
\
This function requires at least Julia 1.11.\
\
See also [`ispath`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.ispath), [`isexecutable`](https://docs.julialang.org/en/v1/base/io-network/#Base.isexecutable), [`iswritable`](https://docs.julialang.org/en/v1/base/io-network/#Base.iswritable).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/filesystem.jl#L395-L413)\
\
**[`Base.Sys.iswritable`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.iswritable) — Function**\
\
```julia\
iswritable(io)::Bool\
```\
\
Return `false` if the specified IO object is not writable.\
\
**Examples**\
\
```julia-repl\
julia> open("myfile.txt", "w") do io\
           print(io, "Hello world!");\
           iswritable(io)\
       end\
true\
\
julia> open("myfile.txt", "r") do io\
           iswritable(io)\
       end\
false\
\
julia> rm("myfile.txt")\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/io.jl#L178-L198)\
\
```julia\
iswritable(path::String)\
```\
\
Return `true` if the access permissions for the given `path` permitted writing by the current user.\
\
This permission may change before the user calls `open`, so it is recommended to just call `open` alone and handle the error if that fails, rather than calling `iswritable` first.\
\
Currently this function does not correctly interrogate filesystem ACLs on Windows, therefore it can return wrong results.\
\
This function requires at least Julia 1.11.\
\
See also [`ispath`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.ispath), [`isexecutable`](https://docs.julialang.org/en/v1/base/io-network/#Base.isexecutable), [`isreadable`](https://docs.julialang.org/en/v1/base/io-network/#Base.isreadable).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/filesystem.jl#L422-L440)\
\
**[`Base.Sys.which`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.which) — Function**\
\
```julia\
Sys.which(program_name::String)\
```\
\
Given a program name, search the current `PATH` to find the first binary with the proper executable permissions that can be run and return an absolute path to it, or return `nothing` if no such program is available. If a path with a directory in it is passed in for `program_name`, tests that exact path for executable permissions only (with `.exe` and `.com` extensions added on Windows platforms); no searching of `PATH` is performed.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L623-L632)\
\
**[`Base.Sys.username`](https://docs.julialang.org/en/v1/base/base/#Base.Sys.username) — Function**\
\
```julia\
Sys.username()::String\
```\
\
Return the username for the current user. If the username cannot be determined or is empty, this function throws an error.\
\
To retrieve a username that is overridable via an environment variable, e.g., `USER`, consider using\
\
```julia\
user = get(Sys.username, ENV, "USER")\
```\
\
This function requires at least Julia 1.11.\
\
See also [`homedir`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.homedir).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/sysinfo.jl#L702-L718)\
\
**[`Base.@static`](https://docs.julialang.org/en/v1/base/base/#Base.@static) — Macro**\
\
```julia\
@static\
```\
\
Partially evaluate an expression at macro expansion time.\
\
This is useful in cases where a construct would be invalid in some cases, such as a `ccall` to an os-dependent function, or macros defined in packages that are not imported.\
\
`@static` requires a conditional. The conditional can be in an `if` statement, a ternary operator, or `&&``||`. The conditional is evaluated by recursively expanding macros, lowering and executing the resulting expressions. Then, the matching branch (if any) is returned. All the other branches of the conditional are deleted before they are macro-expanded (and lowered or executed).\
\
**Example**\
\
Suppose we want to parse an expression `expr` that is valid only on macOS. We could solve this problem using `@static` with `@static if Sys.isapple() expr end`. In case we had `expr_apple` for macOS and `expr_others` for the other operating systems, the solution with `@static` would be `@static Sys.isapple() ? expr_apple : expr_others`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/osutils.jl#L3-L23)\
\
## [Versioning](https://docs.julialang.org/en/v1/base/base/#Versioning)\
\
**[`Base.VersionNumber`](https://docs.julialang.org/en/v1/base/base/#Base.VersionNumber) — Type**\
\
```julia\
VersionNumber\
```\
\
Version number type which follows the specifications of [semantic versioning (semver)](https://semver.org/spec/v2.0.0-rc.2.html), composed of major, minor and patch numeric values, followed by pre-release and build alphanumeric annotations.\
\
`VersionNumber` objects can be compared with all of the standard comparison operators (`==`, `<`, `<=`, etc.), with the result following semver v2.0.0-rc.2 rules.\
\
`VersionNumber` has the following public fields:\
\
- `v.major::Integer`\
- `v.minor::Integer`\
- `v.patch::Integer`\
- `v.prerelease::Tuple{Vararg{Union{Integer, AbstractString}}}`\
- `v.build::Tuple{Vararg{Union{Integer, AbstractString}}}`\
\
See also [`@v_str`](https://docs.julialang.org/en/v1/base/base/#Base.@v_str) to efficiently construct `VersionNumber` objects from semver-format literal strings, [`VERSION`](https://docs.julialang.org/en/v1/base/constants/#Base.VERSION) for the `VersionNumber` of Julia itself, and [Version Number Literals](https://docs.julialang.org/en/v1/manual/strings/#man-version-number-literals) in the manual.\
\
**Examples**\
\
```julia-repl\
julia> a = VersionNumber(1, 2, 3)\
v"1.2.3"\
\
julia> a >= v"1.2"\
true\
\
julia> b = VersionNumber("2.0.1-rc1")\
v"2.0.1-rc1"\
\
julia> b >= v"2.0.1"\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/version.jl#L8-L45)\
\
**[`Base.@v_str`](https://docs.julialang.org/en/v1/base/base/#Base.@v_str) — Macro**\
\
```julia\
@v_str\
```\
\
String macro used to parse a string to a [`VersionNumber`](https://docs.julialang.org/en/v1/base/base/#Base.VersionNumber).\
\
**Examples**\
\
```julia-repl\
julia> v"1.2.3"\
v"1.2.3"\
\
julia> v"2.0.1-rc1"\
v"2.0.1-rc1"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/version.jl#L154-L167)\
\
## [Errors](https://docs.julialang.org/en/v1/base/base/#Errors)\
\
**[`Base.error`](https://docs.julialang.org/en/v1/base/base/#Base.error) — Function**\
\
```julia\
error(msg...)\
```\
\
Raise an `ErrorException` with a message constructed by `string(msg...)`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L47-L51)\
\
```julia\
error(message::AbstractString)\
```\
\
Raise an `ErrorException` with the given message.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L39-L43)\
\
**[`Core.throw`](https://docs.julialang.org/en/v1/base/base/#Core.throw) — Function**\
\
```julia\
throw(e)\
```\
\
Throw an object as an exception.\
\
See also: [`rethrow`](https://docs.julialang.org/en/v1/base/base/#Base.rethrow), [`error`](https://docs.julialang.org/en/v1/base/base/#Base.error).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L19-L25)\
\
**[`Base.rethrow`](https://docs.julialang.org/en/v1/base/base/#Base.rethrow) — Function**\
\
```julia\
rethrow()\
```\
\
Rethrow the current exception from within a `catch` block. The rethrown exception will continue propagation as if it had not been caught.\
\
The alternative form `rethrow(e)` allows you to associate an alternative exception object `e` with the current backtrace. However this misrepresents the program state at the time of the error so you're encouraged to instead throw a new exception using `throw(e)`. In Julia 1.1 and above, using `throw(e)` will preserve the root cause exception on the stack, as described in [`current_exceptions`](https://docs.julialang.org/en/v1/base/base/#Base.current_exceptions).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L57-L70)\
\
**[`Base.backtrace`](https://docs.julialang.org/en/v1/base/base/#Base.backtrace) — Function**\
\
```julia\
backtrace()\
```\
\
Get a backtrace object for the current program point.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L114-L118)\
\
**[`Base.catch_backtrace`](https://docs.julialang.org/en/v1/base/base/#Base.catch_backtrace) — Function**\
\
```julia\
catch_backtrace()\
```\
\
Get the backtrace of the current exception, for use within `catch` blocks.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L128-L132)\
\
**[`Base.current_exceptions`](https://docs.julialang.org/en/v1/base/base/#Base.current_exceptions) — Function**\
\
```julia\
current_exceptions(task::Task=current_task(); [backtrace::Bool=true])\
```\
\
Get the stack of exceptions currently being handled. For nested catch blocks there may be more than one current exception in which case the most recently thrown exception is last in the stack. The stack is returned as an `ExceptionStack` which is an AbstractVector of named tuples `(exception,backtrace)`. If `backtrace` is false, the backtrace in each pair will be set to `nothing`.\
\
Explicitly passing `task` will return the current exception stack on an arbitrary task. This is useful for inspecting tasks which have failed due to uncaught exceptions.\
\
This function went by the experimental name `catch_stack()` in Julia 1.1–1.6, and had a plain Vector-of-tuples as a return type.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L142-L159)\
\
**[`Base.@assert`](https://docs.julialang.org/en/v1/base/base/#Base.@assert) — Macro**\
\
```julia\
@assert cond [text]\
```\
\
Throw an [`AssertionError`](https://docs.julialang.org/en/v1/base/base/#Core.AssertionError) if `cond` is `false`. This is the preferred syntax for writing assertions, which are conditions that are assumed to be true, but that the user might decide to check anyways, as an aid to debugging if they fail. The optional message `text` is displayed upon assertion failure.\
\
An assert might be disabled at some optimization levels. Assert should therefore only be used as a debugging tool and not used for authentication verification (e.g., verifying passwords or checking array bounds). The code must not rely on the side effects of running `cond` for the correct behavior of a function.\
\
**Examples**\
\
```julia-repl\
julia> @assert iseven(3) "3 is an odd number!"\
ERROR: AssertionError: 3 is an odd number!\
\
julia> @assert isodd(3) "What even are numbers?"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L207-L229)\
\
**[`Base.Experimental.register_error_hint`](https://docs.julialang.org/en/v1/base/base/#Base.Experimental.register_error_hint) — Function**\
\
```julia\
Experimental.register_error_hint(handler, exceptiontype)\
```\
\
Register a "hinting" function `handler(io, exception)` that can suggest potential ways for users to circumvent errors. `handler` should examine `exception` to see whether the conditions appropriate for a hint are met, and if so generate output to `io`. Packages should call `register_error_hint` from within their `__init__` function.\
\
For specific exception types, `handler` is required to accept additional arguments:\
\
- `MethodError`: provide `handler(io, exc::MethodError, argtypes, kwargs)`, which splits the combined arguments into positional and keyword arguments.\
\
When issuing a hint, the output should typically start with `\n`.\
\
If you define custom exception types, your `showerror` method can support hints by calling [`Experimental.show_error_hints`](https://docs.julialang.org/en/v1/base/base/#Base.Experimental.show_error_hints).\
\
**Examples**\
\
```julia\
julia> module Hinter\
\
       only_int(x::Int)      = 1\
       any_number(x::Number) = 2\
\
       function __init__()\
           Base.Experimental.register_error_hint(MethodError) do io, exc, argtypes, kwargs\
               if exc.f == only_int\
                    # Color is not necessary, this is just to show it's possible.\
                    print(io, "\nDid you mean to call ")\
                    printstyled(io, "`any_number`?", color=:cyan)\
               end\
           end\
       end\
\
       end\
```\
\
Then if you call `Hinter.only_int` on something that isn't an `Int` (thereby triggering a `MethodError`), it issues the hint:\
\
```julia\
julia> Hinter.only_int(1.0)\
ERROR: MethodError: no method matching only_int(::Float64)\
The function `only_int` exists, but no method is defined for this combination of argument types.\
Did you mean to call `any_number`?\
Closest candidates are:\
    ...\
```\
\
Custom error hints are available as of Julia 1.5.\
\
This interface is experimental and subject to change or removal without notice. To insulate yourself against changes, consider putting any registrations inside an `if isdefined(Base.Experimental, :register_error_hint) ... end` block.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/experimental.jl#L238-L296)\
\
**[`Base.Experimental.show_error_hints`](https://docs.julialang.org/en/v1/base/base/#Base.Experimental.show_error_hints) — Function**\
\
```julia\
Experimental.show_error_hints(io, ex, args...)\
```\
\
Invoke all handlers from [`Experimental.register_error_hint`](https://docs.julialang.org/en/v1/base/base/#Base.Experimental.register_error_hint) for the particular exception type `typeof(ex)` and all of its supertypes. `args` must contain any other arguments expected by the handler for that type.\
\
Custom error hints are available as of Julia 1.5.\
\
This interface is experimental and subject to change or removal without notice.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/experimental.jl#L308-L319)\
\
**[`Core.ArgumentError`](https://docs.julialang.org/en/v1/base/base/#Core.ArgumentError) — Type**\
\
```julia\
ArgumentError(msg)\
```\
\
The arguments passed to a function are invalid. `msg` is a descriptive error message.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3341-L3346)\
\
**[`Core.AssertionError`](https://docs.julialang.org/en/v1/base/base/#Core.AssertionError) — Type**\
\
```julia\
AssertionError([msg])\
```\
\
The asserted condition did not evaluate to `true`. Optional argument `msg` is a descriptive error string.\
\
**Examples**\
\
```julia-repl\
julia> @assert false "this is not true"\
ERROR: AssertionError: this is not true\
```\
\
`AssertionError` is usually thrown from [`@assert`](https://docs.julialang.org/en/v1/base/base/#Base.@assert).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3357-L3370)\
\
**[`Core.BoundsError`](https://docs.julialang.org/en/v1/base/base/#Core.BoundsError) — Type**\
\
```julia\
BoundsError([a],[i])\
```\
\
An indexing operation into an array, `a`, tried to access an out-of-bounds element at index `i`.\
\
**Examples**\
\
```julia-repl\
julia> A = fill(1.0, 7);\
\
julia> A[8]\
ERROR: BoundsError: attempt to access 7-element Vector{Float64} at index [8]\
\
\
julia> B = fill(1.0, (2,3));\
\
julia> B[2, 4]\
ERROR: BoundsError: attempt to access 2×3 Matrix{Float64} at index [2, 4]\
\
\
julia> B[9]\
ERROR: BoundsError: attempt to access 2×3 Matrix{Float64} at index [9]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1860-L1883)\
\
**[`Base.CompositeException`](https://docs.julialang.org/en/v1/base/base/#Base.CompositeException) — Type**\
\
```julia\
CompositeException\
```\
\
Wrap a `Vector` of exceptions thrown by a [`Task`](https://docs.julialang.org/en/v1/base/parallel/#Core.Task) (e.g. generated from a remote worker over a channel or an asynchronously executing local I/O write or a remote worker under `pmap`) with information about the series of exceptions. For example, if a group of workers are executing several tasks, and multiple workers fail, the resulting `CompositeException` will contain a "bundle" of information from each worker indicating where and why the exception(s) occurred.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/task.jl#L38-L45)\
\
**[`Base.DimensionMismatch`](https://docs.julialang.org/en/v1/base/base/#Base.DimensionMismatch) — Type**\
\
```julia\
DimensionMismatch([msg])\
```\
\
The objects called do not have matching dimensionality. Optional argument `msg` is a descriptive error string.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/array.jl#L5-L10)\
\
**[`Core.DivideError`](https://docs.julialang.org/en/v1/base/base/#Core.DivideError) — Type**\
\
```julia\
DivideError()\
```\
\
Integer division was attempted with a denominator value of 0.\
\
**Examples**\
\
```julia-repl\
julia> 2/0\
Inf\
\
julia> div(2, 0)\
ERROR: DivideError: integer division error\
Stacktrace:\
[...]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2180-L2195)\
\
**[`Core.DomainError`](https://docs.julialang.org/en/v1/base/base/#Core.DomainError) — Type**\
\
```julia\
DomainError(val)\
DomainError(val, msg)\
```\
\
The argument `val` to a function or constructor is outside the valid domain.\
\
**Examples**\
\
```julia-repl\
julia> sqrt(-1)\
ERROR: DomainError with -1.0:\
sqrt was called with a negative real argument but will only return a complex result if called with a complex argument. Try sqrt(Complex(x)).\
Stacktrace:\
[...]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1901-L1915)\
\
**[`Base.EOFError`](https://docs.julialang.org/en/v1/base/base/#Base.EOFError) — Type**\
\
```julia\
EOFError()\
```\
\
No more data was available to read from a file or stream.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/io.jl#L12-L16)\
\
**[`Core.ErrorException`](https://docs.julialang.org/en/v1/base/base/#Core.ErrorException) — Type**\
\
```julia\
ErrorException(msg)\
```\
\
Generic error type. The error message, in the `.msg` field, may provide more specific details.\
\
**Examples**\
\
```julia-repl\
julia> ex = ErrorException("I've done a bad thing");\
\
julia> ex.msg\
"I've done a bad thing"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1739-L1751)\
\
**[`Core.FieldError`](https://docs.julialang.org/en/v1/base/base/#Core.FieldError) — Type**\
\
```julia\
FieldError(type::DataType, field::Symbol)\
```\
\
An operation tried to access invalid `field` on an object of `type`.\
\
Prior to Julia 1.12, invalid field access threw an [`ErrorException`](https://docs.julialang.org/en/v1/base/base/#Core.ErrorException)\
\
See [`getfield`](https://docs.julialang.org/en/v1/base/base/#Core.getfield)\
\
**Examples**\
\
```julia-repl\
julia> struct AB\
          a::Float32\
          b::Float64\
       end\
\
julia> ab = AB(1, 3)\
AB(1.0f0, 3.0)\
\
julia> ab.c # field `c` doesn't exist\
ERROR: FieldError: type AB has no field `c`, available fields: `a`, `b`\
Stacktrace:\
[...]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1754-L1779)\
\
**[`Core.InexactError`](https://docs.julialang.org/en/v1/base/base/#Core.InexactError) — Type**\
\
```julia\
InexactError(name::Symbol, T, val)\
```\
\
Cannot exactly convert `val` to type `T` in a method of function `name`.\
\
**Examples**\
\
```julia-repl\
julia> convert(Float64, 1+2im)\
ERROR: InexactError: Float64(1 + 2im)\
Stacktrace:\
[...]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1886-L1898)\
\
**[`Core.InterruptException`](https://docs.julialang.org/en/v1/base/base/#Core.InterruptException) — Type**\
\
```julia\
InterruptException()\
```\
\
The process was stopped by a terminal interrupt (CTRL+C).\
\
Note that, in Julia script started without `-i` (interactive) option, `InterruptException` is not thrown by default. Calling [`Base.exit_on_sigint(false)`](https://docs.julialang.org/en/v1/base/c/#Base.exit_on_sigint) in the script can recover the behavior of the REPL. Alternatively, a Julia script can be started with\
\
```sh\
julia -e "include(popfirst!(ARGS))" script.jl\
```\
\
to let `InterruptException` be thrown by CTRL+C during the execution.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2037-L2053)\
\
**[`Base.KeyError`](https://docs.julialang.org/en/v1/base/base/#Base.KeyError) — Type**\
\
```julia\
KeyError(key)\
```\
\
An indexing operation into an `AbstractDict` (`Dict`) or `Set` like object tried to access or delete a non-existent element.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/abstractdict.jl#L5-L10)\
\
**[`Core.LoadError`](https://docs.julialang.org/en/v1/base/base/#Core.LoadError) — Type**\
\
```julia\
LoadError(file::AbstractString, line::Int, error)\
```\
\
An error occurred while [`include`](https://docs.julialang.org/en/v1/base/base/#Base.include)ing, [`require`](https://docs.julialang.org/en/v1/base/base/#Base.require)ing, or [`using`](https://docs.julialang.org/en/v1/base/base/#using) a file. The error specifics should be available in the `.error` field.\
\
LoadErrors are no longer emitted by `@macroexpand`, `@macroexpand1`, and `macroexpand` as of Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3373-L3381)\
\
**[`Core.MethodError`](https://docs.julialang.org/en/v1/base/base/#Core.MethodError) — Type**\
\
```julia\
MethodError(f, args)\
```\
\
A method with the required type signature does not exist in the given generic function. Alternatively, there is no unique most-specific method.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3349-L3354)\
\
**[`Base.MissingException`](https://docs.julialang.org/en/v1/base/base/#Base.MissingException) — Type**\
\
```julia\
MissingException(msg)\
```\
\
Exception thrown when a [`missing`](https://docs.julialang.org/en/v1/base/base/#Base.missing) value is encountered in a situation where it is not supported. The error message, in the `msg` field may provide more specific details.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/missing.jl#L7-L13)\
\
**[`Core.OutOfMemoryError`](https://docs.julialang.org/en/v1/base/base/#Core.OutOfMemoryError) — Type**\
\
```julia\
OutOfMemoryError()\
```\
\
An operation allocated too much memory for either the system or the garbage collector to handle properly.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1852-L1857)\
\
**[`Core.ReadOnlyMemoryError`](https://docs.julialang.org/en/v1/base/base/#Core.ReadOnlyMemoryError) — Type**\
\
```julia\
ReadOnlyMemoryError()\
```\
\
An operation tried to write to memory that is read-only.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1732-L1736)\
\
**[`Core.OverflowError`](https://docs.julialang.org/en/v1/base/base/#Core.OverflowError) — Type**\
\
```julia\
OverflowError(msg)\
```\
\
The result of an expression is too large for the specified type and will cause a wraparound.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2023-L2027)\
\
**[`Base.ProcessFailedException`](https://docs.julialang.org/en/v1/base/base/#Base.ProcessFailedException) — Type**\
\
```julia\
ProcessFailedException\
```\
\
Indicates problematic exit status of a process. When running commands or pipelines, this is thrown to indicate a nonzero exit code was returned (i.e. that the invoked process failed).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/process.jl#L584-L590)\
\
**[`Base.TaskFailedException`](https://docs.julialang.org/en/v1/base/base/#Base.TaskFailedException) — Type**\
\
```julia\
TaskFailedException\
```\
\
This exception is thrown by a [`wait(t)`](https://docs.julialang.org/en/v1/base/parallel/#Base.wait) call when task `t` fails. `TaskFailedException` wraps the failed task `t`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/task.jl#L69-L74)\
\
**[`Core.StackOverflowError`](https://docs.julialang.org/en/v1/base/base/#Core.StackOverflowError) — Type**\
\
```julia\
StackOverflowError()\
```\
\
The function call grew beyond the size of the call stack. This usually happens when a call recurses infinitely.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1946-L1951)\
\
**[`Base.SystemError`](https://docs.julialang.org/en/v1/base/base/#Base.SystemError) — Type**\
\
```julia\
SystemError(prefix::AbstractString, [errno::Int32])\
```\
\
A system call failed with an error code (in the `errno` global variable).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/io.jl#L19-L23)\
\
**[`Core.TypeError`](https://docs.julialang.org/en/v1/base/base/#Core.TypeError) — Type**\
\
```julia\
TypeError(func::Symbol, context::AbstractString, expected::Type, got)\
```\
\
A type assertion failure, or calling an intrinsic function with an incorrect argument type.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2030-L2034)\
\
**[`Core.UndefKeywordError`](https://docs.julialang.org/en/v1/base/base/#Core.UndefKeywordError) — Type**\
\
```julia\
UndefKeywordError(var::Symbol)\
```\
\
The required keyword argument `var` was not assigned in a function call.\
\
**Examples**\
\
```julia-repl\
julia> function my_func(;my_arg)\
           return my_arg + 1\
       end\
my_func (generic function with 1 method)\
\
julia> my_func()\
ERROR: UndefKeywordError: keyword argument `my_arg` not assigned\
Stacktrace:\
 [1] my_func() at ./REPL[1]:2\
 [2] top-level scope at REPL[2]:1\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2002-L2020)\
\
**[`Core.UndefRefError`](https://docs.julialang.org/en/v1/base/base/#Core.UndefRefError) — Type**\
\
```julia\
UndefRefError()\
```\
\
The item or field is not defined for the given object.\
\
**Examples**\
\
```julia-repl\
julia> struct MyType\
           a::Vector{Int}\
           MyType() = new()\
       end\
\
julia> A = MyType()\
MyType(#undef)\
\
julia> A.a\
ERROR: UndefRefError: access to undefined reference\
Stacktrace:\
[...]\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1791-L1811)\
\
**[`Core.UndefVarError`](https://docs.julialang.org/en/v1/base/base/#Core.UndefVarError) — Type**\
\
```julia\
UndefVarError(var::Symbol, [scope])\
```\
\
A symbol in the current scope is not defined.\
\
**Examples**\
\
```julia-repl\
julia> a\
ERROR: UndefVarError: `a` not defined in `Main`\
\
julia> a = 1;\
\
julia> a\
1\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L1984-L1999)\
\
**[`Base.StringIndexError`](https://docs.julialang.org/en/v1/base/base/#Base.StringIndexError) — Type**\
\
```julia\
StringIndexError(str, i)\
```\
\
An error occurred when trying to access `str` at index `i` that is not valid.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/strings/string.jl#L3-L7)\
\
**[`Core.InitError`](https://docs.julialang.org/en/v1/base/base/#Core.InitError) — Type**\
\
```julia\
InitError(mod::Symbol, error)\
```\
\
An error occurred when running a module's `__init__` function. The actual error thrown is available in the `.error` field.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3384-L3389)\
\
**[`Base.retry`](https://docs.julialang.org/en/v1/base/base/#Base.retry) — Function**\
\
```julia\
retry(f;  delays=ExponentialBackOff(), check=nothing) -> Function\
```\
\
Return an anonymous function that calls function `f`. If an exception arises, `f` is repeatedly called again, each time `check` returns `true`, after waiting the number of seconds specified in `delays`. `check` should input `delays`'s current state and the `Exception`.\
\
Before Julia 1.2 this signature was restricted to `f::Function`.\
\
**Examples**\
\
```julia\
retry(f, delays=fill(5.0, 3))\
retry(f, delays=rand(5:10, 2))\
retry(f, delays=Base.ExponentialBackOff(n=3, first_delay=5, max_delay=1000))\
retry(http_get, check=(s,e)->e.status == "503")(url)\
retry(read, check=(s,e)->isa(e, IOError))(io, 128; all=false)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L283-L302)\
\
**[`Base.ExponentialBackOff`](https://docs.julialang.org/en/v1/base/base/#Base.ExponentialBackOff) — Type**\
\
```julia\
ExponentialBackOff(; n=1, first_delay=0.05, max_delay=10.0, factor=5.0, jitter=0.1)\
```\
\
A [`Float64`](https://docs.julialang.org/en/v1/base/numbers/#Core.Float64) iterator of length `n` whose elements exponentially increase at a rate in the interval `factor` * (1 ± `jitter`). The first element is `first_delay` and all elements are clamped to `max_delay`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/error.jl#L264-L270)\
\
## [Events](https://docs.julialang.org/en/v1/base/base/#Events)\
\
**[`Base.Timer`](https://docs.julialang.org/en/v1/base/base/#Base.Timer-Tuple{Function,%20Real}) — Method**\
\
```julia\
Timer(callback::Function, delay; interval = 0, spawn::Union{Nothing,Bool}=nothing)\
```\
\
Create a timer that runs the function `callback` at each timer expiration.\
\
Waiting tasks are woken and the function `callback` is called after an initial delay of `delay` seconds, and then repeating with the given `interval` in seconds. If `interval` is equal to `0`, the callback is only run once. The function `callback` is called with a single argument, the timer itself. Stop a timer by calling `close`. The `callback` may still be run one final time, if the timer has already expired.\
\
If `spawn` is `true`, the created task will be spawned, meaning that it will be allowed to move thread, which avoids the side-effect of forcing the parent task to get stuck to the thread it is on. If `spawn` is `nothing` (default), the task will be spawned if the parent task isn't sticky.\
\
The `spawn` argument was introduced in Julia 1.12.\
\
**Examples**\
\
Here the first number is printed after a delay of two seconds, then the following numbers are printed quickly.\
\
```julia-repl\
julia> begin\
           i = 0\
           cb(timer) = (global i += 1; println(i))\
           t = Timer(cb, 2, interval=0.2)\
           wait(t)\
           sleep(0.5)\
           close(t)\
       end\
1\
2\
3\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/asyncevent.jl#L326-L362)\
\
**[`Base.Timer`](https://docs.julialang.org/en/v1/base/base/#Base.Timer) — Type**\
\
```julia\
Timer(delay; interval = 0)\
```\
\
Create a timer that wakes up tasks waiting for it (by calling [`wait`](https://docs.julialang.org/en/v1/base/parallel/#Base.wait) on the timer object).\
\
Waiting tasks are woken after an initial delay of at least `delay` seconds, and then repeating after at least `interval` seconds again elapse. If `interval` is equal to `0`, the timer is only triggered once. When the timer is closed (by [`close`](https://docs.julialang.org/en/v1/base/io-network/#Base.close)) waiting tasks are woken with an error. Use [`isopen`](https://docs.julialang.org/en/v1/base/io-network/#Base.isopen) to check whether a timer is still active. An inactive timer will not fire. Use `t.timeout` and `t.interval` to read the setup conditions of a `Timer` `t`.\
\
```julia-repl\
julia> t = Timer(1.0; interval=0.5)\
Timer (open, timeout: 1.0 s, interval: 0.5 s) @0x000000010f4e6e90\
\
julia> isopen(t)\
true\
\
julia> t.timeout\
1.0\
\
julia> close(t)\
\
julia> isopen(t)\
false\
```\
\
`interval` is subject to accumulating time skew. If you need precise events at a particular absolute time, create a new timer at each expiration with the difference to the next time computed.\
\
A `Timer` requires yield points to update its state. For instance, `isopen(t::Timer)` cannot be used to timeout a non-yielding while loop.\
\
!!! compat "Julia 1.12 The `timeout` and `interval` readable properties were added in Julia 1.12.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/asyncevent.jl#L70-L108)\
\
**[`Base.AsyncCondition`](https://docs.julialang.org/en/v1/base/base/#Base.AsyncCondition) — Type**\
\
```julia\
AsyncCondition()\
```\
\
Create an async condition that wakes up tasks waiting for it (by calling [`wait`](https://docs.julialang.org/en/v1/base/parallel/#Base.wait) on the object) when notified from C by a call to `uv_async_send`. Waiting tasks are woken with an error when the object is closed (by [`close`](https://docs.julialang.org/en/v1/base/io-network/#Base.close)). Use [`isopen`](https://docs.julialang.org/en/v1/base/io-network/#Base.isopen) to check whether it is still active. A closed condition is inactive and will not wake up tasks.\
\
This provides an implicit acquire & release memory ordering between the sending and waiting threads.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/asyncevent.jl#L5-L16)\
\
**[`Base.AsyncCondition`](https://docs.julialang.org/en/v1/base/base/#Base.AsyncCondition-Tuple{Function}) — Method**\
\
```julia\
AsyncCondition(callback::Function)\
```\
\
Create an async condition that calls the given `callback` function. The `callback` is passed one argument, the async condition object itself.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/asyncevent.jl#L41-L46)\
\
## [Reflection](https://docs.julialang.org/en/v1/base/base/#Reflection)\
\
**[`Base.nameof`](https://docs.julialang.org/en/v1/base/base/#Base.nameof-Tuple{Module}) — Method**\
\
```julia\
nameof(m::Module)::Symbol\
```\
\
Get the name of a `Module` as a [`Symbol`](https://docs.julialang.org/en/v1/base/base/#Core.Symbol).\
\
**Examples**\
\
```julia-repl\
julia> nameof(Base.Broadcast)\
:Broadcast\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L406-L416)\
\
**[`Base.parentmodule`](https://docs.julialang.org/en/v1/base/base/#Base.parentmodule) — Function**\
\
```julia\
parentmodule(m::Method)::Module\
```\
\
Return the module in which the given method `m` is defined.\
\
Passing a `Method` as an argument requires Julia 1.9 or later.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1034-L1041)\
\
```julia\
parentmodule(f::Function, types)::Module\
```\
\
Determine the module containing the first method of a generic function `f` matching the specified `types`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1020-L1025)\
\
```julia\
parentmodule(f::Function)::Module\
```\
\
Determine the module containing the (first) definition of a generic function.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L1012-L1017)\
\
```julia\
parentmodule(t::DataType)::Module\
```\
\
Determine the module containing the definition of a (potentially `UnionAll`-wrapped) `DataType`.\
\
**Examples**\
\
```julia-repl\
julia> module Foo\
           struct Int end\
       end\
Foo\
\
julia> parentmodule(Int)\
Core\
\
julia> parentmodule(Foo.Int)\
Foo\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L434-L452)\
\
```julia\
parentmodule(m::Module)::Module\
```\
\
Get a module's enclosing `Module`. `Main` is its own parent.\
\
See also: [`names`](https://docs.julialang.org/en/v1/base/base/#Base.names), [`nameof`](https://docs.julialang.org/en/v1/base/base/#Base.nameof-Tuple{DataType}), [`fullname`](https://docs.julialang.org/en/v1/base/base/#Base.fullname), [`@__MODULE__`](https://docs.julialang.org/en/v1/base/base/#Base.@__MODULE__).\
\
**Examples**\
\
```julia-repl\
julia> parentmodule(Main)\
Main\
\
julia> parentmodule(Base.Broadcast)\
Base\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L5-L20)\
\
**[`Base.pathof`](https://docs.julialang.org/en/v1/base/base/#Base.pathof-Tuple{Module}) — Method**\
\
```julia\
pathof(m::Module)\
```\
\
Return the path of the `m.jl` file that was used to `import` module `m`, or `nothing` if `m` was not imported from a package.\
\
Use [`dirname`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.dirname) to get the directory part and [`basename`](https://docs.julialang.org/en/v1/base/file/#Base.Filesystem.basename) to get the file name part of the path.\
\
See also [`pkgdir`](https://docs.julialang.org/en/v1/base/base/#Base.pkgdir-Tuple{Module}).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L534-L544)\
\
**[`Base.pkgdir`](https://docs.julialang.org/en/v1/base/base/#Base.pkgdir-Tuple{Module}) — Method**\
\
```julia\
pkgdir(m::Module[, paths::String...])\
```\
\
Return the root directory of the package that declared module `m`, or `nothing` if `m` was not declared in a package. Optionally further path component strings can be provided to construct a path within the package root.\
\
To get the root directory of the package that implements the current module the form `pkgdir(@__MODULE__)` can be used.\
\
If an extension module is given, the root of the parent package is returned.\
\
```julia-repl\
julia> pkgdir(Foo)\
"/path/to/Foo.jl"\
\
julia> pkgdir(Foo, "src", "file.jl")\
"/path/to/Foo.jl/src/file.jl"\
```\
\
See also [`pathof`](https://docs.julialang.org/en/v1/base/base/#Base.pathof-Tuple{Module}).\
\
The optional argument `paths` requires at least Julia 1.7.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L556-L581)\
\
**[`Base.pkgversion`](https://docs.julialang.org/en/v1/base/base/#Base.pkgversion-Tuple{Module}) — Method**\
\
```julia\
pkgversion(m::Module)\
```\
\
If the module `m` belongs to a versioned package, return the version number of that package. Otherwise return `nothing`.\
\
The version is read from the package's Project.toml during package load.\
\
To get the version of the package that imported the current module the form `pkgversion(@__MODULE__)` can be used.\
\
This function was introduced in Julia 1.9.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L613-L627)\
\
**[`Base.moduleroot`](https://docs.julialang.org/en/v1/base/base/#Base.moduleroot) — Function**\
\
```julia\
moduleroot(m::Module)::Module\
```\
\
Find the root module of a given module. This is the first module in the chain of parent modules of `m` which is either a registered root module or which is its own parent module.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L25-L31)\
\
**[`__module__`](https://docs.julialang.org/en/v1/base/base/#__module__) — Keyword**\
\
```julia\
__module__\
```\
\
The argument `__module__` is only visible inside the macro, and it provides information (in the form of a `Module` object) about the expansion context of the macro invocation. See the manual section on [Macro invocation](https://docs.julialang.org/en/v1/manual/metaprogramming/#Macro-invocation) for more information.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L265-L271)\
\
**[`__source__`](https://docs.julialang.org/en/v1/base/base/#__source__) — Keyword**\
\
```julia\
__source__\
```\
\
The argument `__source__` is only visible inside the macro, and it provides information (in the form of a `LineNumberNode` object) about the parser location of the `@` sign from the macro invocation. See the manual section on [Macro invocation](https://docs.julialang.org/en/v1/manual/metaprogramming/#Macro-invocation) for more information.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L274-L280)\
\
**[`Base.@__MODULE__`](https://docs.julialang.org/en/v1/base/base/#Base.@__MODULE__) — Macro**\
\
```julia\
@__MODULE__ -> Module\
```\
\
Get the `Module` of the toplevel eval, which is the `Module` code is currently being read from.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L42-L47)\
\
**[`Base.@__FUNCTION__`](https://docs.julialang.org/en/v1/base/base/#Base.@__FUNCTION__) — Macro**\
\
```julia\
@__FUNCTION__\
```\
\
Get the innermost enclosing function object.\
\
`@__FUNCTION__` has the same scoping behavior as `return`: when used inside a closure, it refers to the closure and not the outer function. Some macros, including [`@spawn`](https://docs.julialang.org/en/v1/base/multi-threading/#Base.Threads.@spawn), [`@async`](https://docs.julialang.org/en/v1/base/parallel/#Base.@async), etc., wrap their input in closures. When `@__FUNCTION__` is used within such code, it will refer to the closure created by the macro rather than the enclosing function.\
\
**Examples**\
\
`@__FUNCTION__` enables recursive anonymous functions:\
\
```julia-repl\
julia> factorial = (n -> n <= 1 ? 1 : n * (@__FUNCTION__)(n - 1));\
\
julia> factorial(5)\
120\
```\
\
`@__FUNCTION__` can be combined with `nameof` to identify a function's name from within its body:\
\
```julia-repl\
julia> bar() = nameof(@__FUNCTION__);\
\
julia> bar()\
:bar\
```\
\
This macro requires at least Julia 1.13.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L184-L219)\
\
**[`Base.@__FILE__`](https://docs.julialang.org/en/v1/base/base/#Base.@__FILE__) — Macro**\
\
```julia\
@__FILE__ -> String\
```\
\
Expand to a string with the path to the file containing the macrocall, or an empty string if evaluated by `julia -e <expr>`. Return `nothing` if the macro was missing parser source information. Alternatively see [`PROGRAM_FILE`](https://docs.julialang.org/en/v1/base/constants/#Base.PROGRAM_FILE).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L4455-L4462)\
\
**[`Base.@__DIR__`](https://docs.julialang.org/en/v1/base/base/#Base.@__DIR__) — Macro**\
\
```julia\
@__DIR__ -> String\
```\
\
Macro to obtain the absolute path of the current directory as a string.\
\
If in a script, returns the directory of the script containing the `@__DIR__` macrocall. If run from a REPL or if evaluated by `julia -e <expr>`, returns the current working directory.\
\
**Examples**\
\
The example illustrates the difference in the behaviors of `@__DIR__` and `pwd()`, by creating a simple script in a different directory than the current working one and executing both commands:\
\
```julia-repl\
julia> cd("/home/JuliaUser") # working directory\
\
julia> # create script at /home/JuliaUser/Projects\
       open("/home/JuliaUser/Projects/test.jl","w") do io\
           print(io, """\
               println("@__DIR__ = ", @__DIR__)\
               println("pwd() = ", pwd())\
           """)\
       end\
\
julia> # outputs script directory and current working directory\
       include("/home/JuliaUser/Projects/test.jl")\
@__DIR__ = /home/JuliaUser/Projects\
pwd() = /home/JuliaUser\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L4468-L4497)\
\
**[`Base.@__LINE__`](https://docs.julialang.org/en/v1/base/base/#Base.@__LINE__) — Macro**\
\
```julia\
@__LINE__ -> Int\
```\
\
Expand to the line number of the location of the macrocall. Return `0` if the line number could not be determined.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/essentials.jl#L1213-L1218)\
\
**[`Base.fullname`](https://docs.julialang.org/en/v1/base/base/#Base.fullname) — Function**\
\
```julia\
fullname(m::Module)\
```\
\
Get the fully-qualified name of a module as a tuple of symbols. For example,\
\
**Examples**\
\
```julia-repl\
julia> fullname(Base.Iterators)\
(:Base, :Iterators)\
\
julia> fullname(Main)\
(:Main,)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L52-L65)\
\
**[`Base.names`](https://docs.julialang.org/en/v1/base/base/#Base.names) — Function**\
\
```julia\
names(x::Module; all::Bool=false, imported::Bool=false, usings::Bool=false, world::UInt=Base.tls_world_age())::Vector{Symbol}\
```\
\
Get a vector of the public names of a `Module`, excluding deprecated names. If `all` is true, then the list also includes non-public names defined in the module, deprecated names, and compiler-generated names. If `imported` is true, then names explicitly imported from other modules are also included. If `usings` is true, then names explicitly or implicitly imported via `using` are also included. Names are returned in sorted order.\
\
As a special case, all names defined in `Main` are considered "public", since it is not idiomatic to explicitly mark names from `Main` as public.\
\
The `world` argument controls the world age used to look up binding partitions, defaulting to the current task's world age. Pass `world=Base.get_world_counter()` to include names from the latest world.\
\
`sym ∈ names(SomeModule)` does *not* imply `isdefined(SomeModule, sym)`. `names` may return symbols marked with `public` or `export`, even if they are not defined in the module.\
\
`names` may return duplicate names. The duplication happens, e.g. if an `import`ed name conflicts with an already existing identifier.\
\
The `usings` argument requires Julia 1.12 or later.\
\
See also: [`Base.isexported`](https://docs.julialang.org/en/v1/base/base/#Base.isexported), [`Base.ispublic`](https://docs.julialang.org/en/v1/base/base/#Base.ispublic), [`Base.@locals`](https://docs.julialang.org/en/v1/base/base/#Base.@locals), [`@__MODULE__`](https://docs.julialang.org/en/v1/base/base/#Base.@__MODULE__).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L90-L121)\
\
**[`Base.isexported`](https://docs.julialang.org/en/v1/base/base/#Base.isexported) — Function**\
\
```julia\
isexported(m::Module, s::Symbol)::Bool\
```\
\
Returns whether a symbol is exported from a module.\
\
See also: [`ispublic`](https://docs.julialang.org/en/v1/base/base/#Base.ispublic), [`names`](https://docs.julialang.org/en/v1/base/base/#Base.names)\
\
```julia-repl\
julia> module Mod\
           export foo\
           public bar\
       end\
Mod\
\
julia> Base.isexported(Mod, :foo)\
true\
\
julia> Base.isexported(Mod, :bar)\
false\
\
julia> Base.isexported(Mod, :baz)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L127-L150)\
\
**[`Base.ispublic`](https://docs.julialang.org/en/v1/base/base/#Base.ispublic) — Function**\
\
```julia\
ispublic(m::Module, s::Symbol)::Bool\
```\
\
Returns whether a symbol is marked as public in a module.\
\
Exported symbols are considered public.\
\
This function and the notion of publicity were added in Julia 1.11.\
\
See also: [`isexported`](https://docs.julialang.org/en/v1/base/base/#Base.isexported), [`names`](https://docs.julialang.org/en/v1/base/base/#Base.names)\
\
```julia-repl\
julia> module Mod\
           export foo\
           public bar\
       end\
Mod\
\
julia> Base.ispublic(Mod, :foo)\
true\
\
julia> Base.ispublic(Mod, :bar)\
true\
\
julia> Base.ispublic(Mod, :baz)\
false\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L153-L181)\
\
**[`Base.nameof`](https://docs.julialang.org/en/v1/base/base/#Base.nameof-Tuple{Function}) — Method**\
\
```julia\
nameof(f::Function)::Symbol\
```\
\
Get the name of a generic `Function` as a symbol. For anonymous functions, this is a compiler-generated name. For explicitly-declared subtypes of `Function`, it is the name of the function's type.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L996-L1002)\
\
**[`Base.functionloc`](https://docs.julialang.org/en/v1/base/base/#Base.functionloc-Tuple{Any,%20Any}) — Method**\
\
```julia\
functionloc(f::Function, types)\
```\
\
Return a tuple `(filename,line)` giving the location of a generic `Function` definition.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/methodshow.jl#L178-L182)\
\
**[`Base.functionloc`](https://docs.julialang.org/en/v1/base/base/#Base.functionloc-Tuple{Method}) — Method**\
\
```julia\
functionloc(m::Method)\
```\
\
Return a tuple `(filename,line)` giving the location of a `Method` definition.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/methodshow.jl#L165-L169)\
\
**[`Base.@locals`](https://docs.julialang.org/en/v1/base/base/#Base.@locals) — Macro**\
\
```julia\
@locals()\
```\
\
Construct a dictionary of the names (as symbols) and values of all local variables defined as of the call site.\
\
This macro requires at least Julia 1.1.\
\
**Examples**\
\
```julia-repl\
julia> let x = 1, y = 2\
           Base.@locals\
       end\
Dict{Symbol, Any} with 2 entries:\
  :y => 2\
  :x => 1\
\
julia> function f(x)\
           local y\
           show(Base.@locals); println()\
           for i = 1:1\
               show(Base.@locals); println()\
           end\
           y = 2\
           show(Base.@locals); println()\
           nothing\
       end;\
\
julia> f(42)\
Dict{Symbol, Any}(:x => 42)\
Dict{Symbol, Any}(:i => 1, :x => 42)\
Dict{Symbol, Any}(:y => 2, :x => 42)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/runtime_internals.jl#L525-L559)\
\
**[`Core.getglobal`](https://docs.julialang.org/en/v1/base/base/#Core.getglobal) — Function**\
\
```julia\
getglobal(module::Module, name::Symbol, [order::Symbol=:monotonic])\
```\
\
Retrieve the value of the binding `name` from the module `module`. Optionally, an atomic ordering can be defined for the operation, otherwise it defaults to monotonic.\
\
While accessing module bindings using [`getfield`](https://docs.julialang.org/en/v1/base/base/#Core.getfield) is still supported to maintain compatibility, using `getglobal` should always be preferred since `getglobal` allows for control over atomic ordering (`getfield` is always monotonic) and better signifies the code's intent both to the user as well as the compiler.\
\
Most users should not have to call this function directly – The [`getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty) function or corresponding syntax (i.e. `module.name`) should be preferred in all but few very specific use cases.\
\
This function requires Julia 1.9 or later.\
\
See also [`getproperty`](https://docs.julialang.org/en/v1/base/base/#Base.getproperty) and [`setglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobal!).\
\
**Examples**\
\
```julia-repl\
julia> a = 1\
1\
\
julia> module M\
       a = 2\
       end;\
\
julia> getglobal(@__MODULE__, :a)\
1\
\
julia> getglobal(M, :a)\
2\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2627-L2664)\
\
**[`Core.setglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobal!) — Function**\
\
```julia\
setglobal!(module::Module, name::Symbol, x, [order::Symbol=:monotonic])\
```\
\
Set or change the value of the binding `name` in the module `module` to `x`. No type conversion is performed, so if a type has already been declared for the binding, `x` must be of appropriate type or an error is thrown.\
\
Additionally, an atomic ordering can be specified for this operation, otherwise it defaults to monotonic.\
\
Users will typically access this functionality through the [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!) function or corresponding syntax (i.e. `module.name = x`) instead, so this is intended only for very specific use cases.\
\
This function requires Julia 1.9 or later.\
\
See also [`setproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.setproperty!) and [`getglobal`](https://docs.julialang.org/en/v1/base/base/#Core.getglobal)\
\
**Examples**\
\
```julia-repl\
julia> module M; global a; end;\
\
julia> M.a  # same as `getglobal(M, :a)`\
ERROR: UndefVarError: `a` not defined in `M`\
Suggestion: add an appropriate import or assignment. This global was declared but not assigned.\
Stacktrace:\
 [1] getproperty(x::Module, f::Symbol)\
   @ Base ./Base_compiler.jl:40\
 [2] top-level scope\
   @ none:1\
\
julia> setglobal!(M, :a, 1)\
1\
\
julia> M.a\
1\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2668-L2707)\
\
**[`Core.modifyglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.modifyglobal!) — Function**\
\
```julia\
modifyglobal!(module::Module, name::Symbol, op, x, [order::Symbol=:monotonic])::Pair\
```\
\
Atomically perform the operations to get and set a global after applying the function `op`.\
\
This function requires Julia 1.11 or later.\
\
See also [`modifyproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.modifyproperty!) and [`setglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobal!).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2732-L2742)\
\
**[`Core.swapglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.swapglobal!) — Function**\
\
```julia\
swapglobal!(module::Module, name::Symbol, x, [order::Symbol=:monotonic])\
```\
\
Atomically perform the operations to simultaneously get and set a global.\
\
This function requires Julia 1.11 or later.\
\
See also [`swapproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.swapproperty!) and [`setglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobal!).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2720-L2729)\
\
**[`Core.setglobalonce!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobalonce!) — Function**\
\
```julia\
setglobalonce!(module::Module, name::Symbol, value,\
              [success_order::Symbol, [fail_order::Symbol=success_order]) -> success::Bool\
```\
\
Atomically perform the operations to set a global to a given value, only if it was previously not set.\
\
This function requires Julia 1.11 or later.\
\
See also [`setpropertyonce!`](https://docs.julialang.org/en/v1/base/base/#Base.setpropertyonce!) and [`setglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobal!).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2759-L2770)\
\
**[`Core.replaceglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.replaceglobal!) — Function**\
\
```julia\
replaceglobal!(module::Module, name::Symbol, expected, desired,\
              [success_order::Symbol, [fail_order::Symbol=success_order]) -> (; old, success::Bool)\
```\
\
Atomically perform the operations to get and conditionally set a global to a given value.\
\
This function requires Julia 1.11 or later.\
\
See also [`replaceproperty!`](https://docs.julialang.org/en/v1/base/base/#Base.replaceproperty!) and [`setglobal!`](https://docs.julialang.org/en/v1/base/base/#Core.setglobal!).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2745-L2756)\
\
**[`Core.declare_const`](https://docs.julialang.org/en/v1/base/base/#Core.declare_const) — Function**\
\
```julia\
declare_const(module::Module, name::Symbol, [x])\
```\
\
Create or replace the constant `name` in `module` with the new value `x`. When replacing, `x` does not need to have the same type as the original constant.\
\
When `x` is not given, `name` becomes an undefined constant; it cannot be read or written to, but can be redefined.\
\
Unlike the syntax `const`, calling this function does not insert `Core.@latestworld` to update the world age of the current frame:\
\
```julia\
julia> begin\
           const x = 1\
           println(x)\
           const x = 2\
           println(x)\
           Core.declare_const(Main, :x, 3)\
           println(x)\
           Core.@latestworld\
           println(x)\
       end\
1\
2\
2\
3\
```\
\
This function requires Julia 1.12 or later. Redefining constants on earlier versions of Julia is unpredictable.\
\
See also [`const`](https://docs.julialang.org/en/v1/base/base/#const).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L2784-L2816)\
\
## [Documentation](https://docs.julialang.org/en/v1/base/base/#Documentation)\
\
(See also the [documentation](https://docs.julialang.org/en/v1/manual/documentation/#man-documentation) chapter.)\
\
**[`Core.@doc`](https://docs.julialang.org/en/v1/base/base/#Core.@doc) — Macro**\
\
**Documentation**\
\
Functions, methods and types can be documented by placing a string before the definition:\
\
```julia\
"""\
    foo(x)\
\
Return a fooified version of `x`.\
"""\
foo(x) = ...\
```\
\
The `@doc` macro can be used directly to both set and retrieve documentation / metadata. The macro has special parsing so that the documented object may occur on the next line:\
\
```julia\
@doc "blah"\
function foo() ...\
```\
\
By default, documentation is written as Markdown, but any object can be used as the first argument.\
\
**Documenting objects separately from their definitions**\
\
You can document an object before or after its definition with\
\
```julia\
@doc "foo" function_to_doc\
@doc "bar" TypeToDoc\
```\
\
For macros, the syntax is `@doc "macro doc" :(Module.@macro)` or `@doc "macro doc" :(string_macro"")` for string macros. Without the quote `:()` the expansion of the macro will be documented.\
\
**Retrieving Documentation**\
\
You can retrieve docs for functions, macros and other objects as follows:\
\
```julia\
@doc foo\
@doc @time\
@doc md""\
```\
\
In Julia 1.11 and newer, retrieving documentation with the `@doc` macro requires that the `REPL` stdlib is loaded.\
\
**Functions & Methods**\
\
Placing documentation before a method definition (e.g. `function foo() ...` or `foo() = ...`) will cause that specific method to be documented, as opposed to the whole function. Method docs are concatenated together in the order they were defined to provide docs for the function.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/Docs.jl#L16-L63)\
\
**[`Base.Docs.HTML`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.HTML) — Type**\
\
`HTML(s)`: Create an object that renders `s` as html.\
\
```julia\
HTML("<div>foo</div>")\
```\
\
You can also use a stream for large amounts of data:\
\
```julia\
HTML() do io\
  println(io, "<div>foo</div>")\
end\
```\
\
`HTML` is currently exported to maintain backwards compatibility, but this export is deprecated. It is recommended to use this type as [`Docs.HTML`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.HTML) or to explicitly import it from `Docs`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/utils.jl#L11-L28)\
\
**[`Base.Docs.Text`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.Text) — Type**\
\
`Text(s)`: Create an object that renders `s` as plain text.\
\
```julia\
Text("foo")\
```\
\
You can also use a stream for large amounts of data:\
\
```julia\
Text() do io\
  println(io, "foo")\
end\
```\
\
`Text` is currently exported to maintain backwards compatibility, but this export is deprecated. It is recommended to use this type as [`Docs.Text`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.Text) or to explicitly import it from `Docs`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/utils.jl#L69-L86)\
\
**[`Base.Docs.hasdoc`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.hasdoc) — Function**\
\
```julia\
Docs.hasdoc(mod::Module, sym::Symbol)::Bool\
```\
\
Return `true` if `sym` in `mod` has a docstring and `false` otherwise.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/Docs.jl#L860-L864)\
\
**[`Base.Docs.undocumented_names`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.undocumented_names) — Function**\
\
```julia\
undocumented_names(mod::Module; private=false)\
```\
\
Return a sorted vector of undocumented symbols in `module` (that is, lacking docstrings). `private=false` (the default) returns only identifiers declared with `public` and/or `export`, whereas `private=true` returns all symbols in the module (excluding compiler-generated hidden symbols starting with `#`).\
\
See also: [`names`](https://docs.julialang.org/en/v1/base/base/#Base.names), [`Docs.hasdoc`](https://docs.julialang.org/en/v1/base/base/#Base.Docs.hasdoc), [`Base.ispublic`](https://docs.julialang.org/en/v1/base/base/#Base.ispublic).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/Docs.jl#L879-L888)\
\
## [Code loading](https://docs.julialang.org/en/v1/base/base/#Code-loading)\
\
**[`Base.identify_package`](https://docs.julialang.org/en/v1/base/base/#Base.identify_package) — Function**\
\
```julia\
Base.identify_package(name::String)::Union{PkgId, Nothing}\
Base.identify_package(where::Union{Module,PkgId}, name::String)::Union{PkgId, Nothing}\
```\
\
Identify the package by its name from the current environment stack, returning its `PkgId`, or `nothing` if it cannot be found.\
\
If only the `name` argument is provided, it searches each environment in the stack and its named direct dependencies.\
\
The `where` argument provides the context from where to search for the package: in this case it first checks if the name matches the context itself, otherwise it searches all recursive dependencies (from the resolved manifest of each environment) until it locates the context `where`, and from there identifies the dependency with the corresponding name.\
\
```julia-repl\
julia> Base.identify_package("Pkg") # Pkg is a dependency of the default environment\
Pkg [44cfe95a-1eb2-52ea-b672-e2afdf69b78f]\
\
julia> using LinearAlgebra\
\
julia> Base.identify_package(LinearAlgebra, "Pkg") # Pkg is not a dependency of LinearAlgebra\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L420-L444)\
\
**[`Base.locate_package`](https://docs.julialang.org/en/v1/base/base/#Base.locate_package) — Function**\
\
```julia\
Base.locate_package(pkg::PkgId)::Union{String, Nothing}\
```\
\
The path to the entry-point file for the package corresponding to the identifier `pkg`, or `nothing` if not found. See also [`identify_package`](https://docs.julialang.org/en/v1/base/base/#Base.identify_package).\
\
```julia-repl\
julia> pkg = Base.identify_package("Pkg")\
Pkg [44cfe95a-1eb2-52ea-b672-e2afdf69b78f]\
\
julia> Base.locate_package(pkg)\
"/path/to/julia/stdlib/v1.13/Pkg/src/Pkg.jl"\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L516-L529)\
\
**[`Base.require`](https://docs.julialang.org/en/v1/base/base/#Base.require) — Function**\
\
```julia\
require(into::Module, module::Symbol)\
```\
\
This function is part of the implementation of [`using`](https://docs.julialang.org/en/v1/base/base/#using) / [`import`](https://docs.julialang.org/en/v1/base/base/#import), if a module is not already defined in `Main`. It can also be called directly to force reloading a module, regardless of whether it has been loaded before (for example, when interactively developing libraries).\
\
Loads a source file, in the context of the `Main` module, on every active node, searching standard locations for files. `require` is considered a top-level operation, so it sets the current `include` path but does not use it to search for files (see help for [`include`](https://docs.julialang.org/en/v1/base/base/#Base.include)). This function is typically used to load library code, and is implicitly called by `using` to load packages.\
\
When searching for files, `require` first looks for package code in the global array [`LOAD_PATH`](https://docs.julialang.org/en/v1/base/constants/#Base.LOAD_PATH). `require` is case-sensitive on all platforms, including those with case-insensitive filesystems like macOS and Windows.\
\
For more details regarding code loading, see the manual sections on [modules](https://docs.julialang.org/en/v1/manual/modules/#modules) and [parallel computing](https://docs.julialang.org/en/v1/manual/distributed-computing/#code-availability).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L2492-L2512)\
\
**[`Base.compilecache`](https://docs.julialang.org/en/v1/base/base/#Base.compilecache) — Function**\
\
```julia\
Base.compilecache(module::PkgId)\
```\
\
Creates a precompiled cache file for a module and all of its dependencies. This can be used to reduce package load times. Cache files are stored in `DEPOT_PATH[1]/compiled`. See [Module initialization and precompilation](https://docs.julialang.org/en/v1/manual/modules/#Module-initialization-and-precompilation) for important notes.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L3403-L3410)\
\
**[`Base.isprecompiled`](https://docs.julialang.org/en/v1/base/base/#Base.isprecompiled) — Function**\
\
```julia\
Base.isprecompiled(pkg::PkgId; ignore_loaded::Bool=false)\
```\
\
Returns whether a given PkgId within the active project is precompiled.\
\
By default this check observes the same approach that code loading takes with respect to when different versions of dependencies are currently loaded to that which is expected. To ignore loaded modules and answer as if in a fresh julia session specify `ignore_loaded=true`.\
\
This function requires at least Julia 1.10.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L1987-L1999)\
\
**[`Base.get_extension`](https://docs.julialang.org/en/v1/base/base/#Base.get_extension) — Function**\
\
```julia\
get_extension(parent::Module, extension::Symbol)\
```\
\
Return the module for `extension` of `parent` or return `nothing` if the extension is not loaded.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L1736-L1740)\
\
## [Internals](https://docs.julialang.org/en/v1/base/base/#Internals)\
\
**[`Base.GC.gc`](https://docs.julialang.org/en/v1/base/base/#Base.GC.gc) — Function**\
\
```julia\
GC.gc([full=true])\
```\
\
Perform garbage collection. The argument `full` determines the kind of collection: a full collection (default) traverses all live objects (i.e. full mark) and should reclaim memory from all unreachable objects. An incremental collection only reclaims memory from young objects which are not reachable.\
\
The GC may decide to perform a full collection even if an incremental collection was requested.\
\
Excessive use will likely lead to poor performance.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L119-L132)\
\
**[`Base.GC.enable`](https://docs.julialang.org/en/v1/base/base/#Base.GC.enable) — Function**\
\
```julia\
GC.enable(on::Bool)\
```\
\
Control whether garbage collection is enabled using a boolean argument (`true` for enabled, `false` for disabled). Return previous GC state.\
\
Disabling garbage collection should be used only with caution, as it can cause memory use to grow without bound.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L136-L145)\
\
**[`Base.GC.@preserve`](https://docs.julialang.org/en/v1/base/base/#Base.GC.@preserve) — Macro**\
\
```julia\
GC.@preserve x1 x2 ... xn expr\
```\
\
Mark the objects `x1, x2, ...` as being *in use* during the evaluation of the expression `expr`. This is only required in unsafe code where `expr` *implicitly uses* memory or other resources owned by one of the `x`s.\
\
*Implicit use* of `x` covers any indirect use of resources logically owned by `x` which the compiler cannot see. Some examples:\
\
- Accessing memory of an object directly via a `Ptr`\
- Passing a pointer to `x` to `ccall`\
- Using resources of `x` which would be cleaned up in the finalizer.\
\
`@preserve` should generally not have any performance impact in typical use cases where it briefly extends object lifetime. In implementation, `@preserve` has effects such as protecting dynamically allocated objects from garbage collection.\
\
**Examples**\
\
When loading from a pointer with `unsafe_load`, the underlying object is implicitly used, for example `x` is implicitly used by `unsafe_load(p)` in the following:\
\
```julia-repl\
julia> let\
           x = Ref{Int}(101)\
           p = Base.unsafe_convert(Ptr{Int}, x)\
           GC.@preserve x unsafe_load(p)\
       end\
101\
```\
\
When passing pointers to `ccall`, the pointed-to object is implicitly used and should be preserved. (Note however that you should normally just pass `x` directly to `ccall` which counts as an explicit use.)\
\
```julia-repl\
julia> let\
           x = "Hello"\
           p = pointer(x)\
           Int(GC.@preserve x @ccall strlen(p::Cstring)::Csize_t)\
           # Preferred alternative\
           Int(@ccall strlen(x::Cstring)::Csize_t)\
       end\
5\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L186-L233)\
\
**[`Base.GC.safepoint`](https://docs.julialang.org/en/v1/base/base/#Base.GC.safepoint) — Function**\
\
```julia\
GC.safepoint()\
```\
\
Inserts a point in the program where garbage collection may run.\
\
Safepoints are fast and do not themselves trigger garbage collection. However, if another thread has requested the GC to run, reaching a safepoint will cause the current thread to block and wait for the GC.\
\
This can be useful in rare cases in multi-threaded programs where some tasks are allocating memory (and hence may need to run GC) but other tasks are doing only simple operations (no allocation, task switches, or I/O), which do not yield control to Julia's runtime, and therefore blocks the GC from running. Calling this function periodically in the non-allocating tasks allows garbage collection to run.\
\
Note that even though safepoints are fast (typically around 2 clock cycles), they can still degrade performance if called in a tight loop.\
\
This function is available as of Julia 1.4.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L242-L263)\
\
**[`Base.GC.enable_logging`](https://docs.julialang.org/en/v1/base/base/#Base.GC.enable_logging) — Function**\
\
```julia\
GC.enable_logging(on::Bool)\
```\
\
When turned on, print statistics about each GC to stderr.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L266-L270)\
\
**[`Base.GC.logging_enabled`](https://docs.julialang.org/en/v1/base/base/#Base.GC.logging_enabled) — Function**\
\
```julia\
GC.logging_enabled()\
```\
\
Return whether GC logging has been enabled via [`GC.enable_logging`](https://docs.julialang.org/en/v1/base/base/#Base.GC.enable_logging).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/gcutils.jl#L275-L279)\
\
**[`Base.Meta.lower`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.lower) — Function**\
\
```julia\
lower(m, x)\
```\
\
Takes the expression `x` and returns an equivalent expression in lowered form for executing in module `m`. See also [`code_lowered`](https://docs.julialang.org/en/v1/base/base/#Base.code_lowered).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L268-L274)\
\
**[`Base.Meta.@lower`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.@lower) — Macro**\
\
```julia\
@lower [m] x\
```\
\
Return lowered form of the expression `x` in module `m`. By default `m` is the module in which the macro is called. See also [`lower`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.lower).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L277-L283)\
\
**[`Base.Meta.parse`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.parse-Tuple{AbstractString,%20Int64}) — Method**\
\
```julia\
parse(str, start; greedy=true, raise=true, depwarn=true, filename="none")\
```\
\
Parse the expression string and return an expression (which could later be passed to eval for execution). `start` is the code unit index into `str` of the first character to start parsing at (as with all string indexing, these are not character indices). If `greedy` is `true` (default), `parse` will try to consume as much input as it can; otherwise, it will stop as soon as it has parsed a valid expression. Incomplete but otherwise syntactically valid expressions will return `Expr(:incomplete, "(error message)")`. If `raise` is `true` (default), syntax errors other than incomplete expressions will raise an error. If `raise` is `false`, `parse` will return an expression that will raise an error upon evaluation. If `depwarn` is `false`, deprecation warnings will be suppressed. The `filename` argument is used to display diagnostics when an error is raised.\
\
```julia-repl\
julia> Meta.parse("(α, β) = 3, 5", 1) # start of string\
(:((α, β) = (3, 5)), 16)\
\
julia> Meta.parse("(α, β) = 3, 5", 1, greedy=false)\
(:((α, β)), 9)\
\
julia> Meta.parse("(α, β) = 3, 5", 16) # end of string\
(nothing, 16)\
\
julia> Meta.parse("(α, β) = 3, 5", 11) # index of 3\
(:((3, 5)), 16)\
\
julia> Meta.parse("(α, β) = 3, 5", 11, greedy=false)\
(3, 13)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L316-L347)\
\
**[`Base.Meta.parse`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.parse-Tuple{AbstractString}) — Method**\
\
```julia\
parse(str; raise=true, depwarn=true, filename="none")\
```\
\
Parse the expression string greedily, returning a single expression. An error is thrown if there are additional characters after the first expression. If `raise` is `true` (default), syntax errors will raise an error; otherwise, `parse` will return an expression that will raise an error upon evaluation. If `depwarn` is `false`, deprecation warnings will be suppressed. The `filename` argument is used to display diagnostics when an error is raised.\
\
```julia-repl\
julia> Meta.parse("x = 3")\
:(x = 3)\
\
julia> Meta.parse("1.0.2")\
ERROR: ParseError:\
# Error @ none:1:1\
1.0.2\
└──┘ ── invalid numeric constant\
[...]\
\
julia> Meta.parse("1.0.2"; raise = false)\
:($(Expr(:error, "invalid numeric constant "1.0."")))\
\
julia> Meta.parse("x = ")\
:($(Expr(:incomplete, "incomplete: premature end of input")))\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L361-L387)\
\
**[`Base.Meta.ParseError`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.ParseError) — Type**\
\
```julia\
ParseError(msg)\
```\
\
The expression passed to the [`parse`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.parse-Tuple{AbstractString,%20Int64}) function could not be interpreted as a valid Julia expression.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L294-L299)\
\
**[`Core.QuoteNode`](https://docs.julialang.org/en/v1/base/base/#Core.QuoteNode) — Type**\
\
```julia\
QuoteNode\
```\
\
A quoted piece of code, that does not support interpolation. See the [manual section about QuoteNodes](https://docs.julialang.org/en/v1/manual/metaprogramming/#man-quote-node) for details.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/docs/basedocs.jl#L3835-L3839)\
\
**[`Base.macroexpand`](https://docs.julialang.org/en/v1/base/base/#Base.macroexpand) — Function**\
\
```julia\
macroexpand(m::Module, x; recursive=true, legacyscope=true)\
```\
\
Take the expression `x` and return an equivalent expression with all macros removed (expanded) for executing in module `m`. The `recursive` keyword controls whether deeper levels of nested macros are also expanded. The `legacyscope` keyword controls whether legacy macroscope expansion is performed. This is demonstrated in the example below:\
\
```julia-repl\
julia> module M\
           macro m1()\
               42\
           end\
           macro m2()\
               :(@m1())\
           end\
       end\
M\
\
julia> macroexpand(M, :(@m2()), recursive=true)\
42\
\
julia> macroexpand(M, :(@m2()), recursive=false)\
:(#= REPL[1]:6 =# @m1)\
```\
\
The `legacyscope` keyword argument requires at least Julia 1.13.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L176-L204)\
\
**[`Base.macroexpand!`](https://docs.julialang.org/en/v1/base/base/#Base.macroexpand!) — Function**\
\
```julia\
macroexpand!(m::Module, x; recursive=true, legacyscope=false)\
```\
\
Take the expression `x` and return an equivalent expression with all macros removed (expanded) for executing in module `m`, modifying `x` in place without copying. The `recursive` keyword controls whether deeper levels of nested macros are also expanded. The `legacyscope` keyword controls whether legacy macroscope expansion is performed.\
\
This function performs macro expansion without the initial copy step, making it more efficient when the original expression is no longer needed. By default, macroscope expansion is disabled for in-place expansion as it can be called separately if needed.\
\
This function modifies the input expression `x` in place. Use `macroexpand` if you need to preserve the original expression.\
\
This function requires at least Julia 1.13.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L209-L227)\
\
**[`Base.@macroexpand`](https://docs.julialang.org/en/v1/base/base/#Base.@macroexpand) — Macro**\
\
```julia\
@macroexpand [mod,] ex\
```\
\
Return equivalent expression with all macros removed (expanded). If two arguments are provided, the first is the module to evaluate in.\
\
There are differences between `@macroexpand` and [`macroexpand`](https://docs.julialang.org/en/v1/base/base/#Base.macroexpand).\
\
- While [`macroexpand`](https://docs.julialang.org/en/v1/base/base/#Base.macroexpand) takes a keyword argument `recursive`, `@macroexpand` is always recursive. For a non recursive macro version, see [`@macroexpand1`](https://docs.julialang.org/en/v1/base/base/#Base.@macroexpand1).\
- While [`macroexpand`](https://docs.julialang.org/en/v1/base/base/#Base.macroexpand) has an explicit `module` argument, `@macroexpand` always expands with respect to the module in which it is called.\
\
This is best seen in the following example:\
\
```julia-repl\
julia> module M\
           macro m()\
               1\
           end\
           function f()\
               (@macroexpand(@m),\
                macroexpand(M, :(@m)),\
                macroexpand(parentmodule(M), :(@m))\
               )\
           end\
       end\
M\
\
julia> macro m()\
           2\
       end\
@m (macro with 1 method)\
\
julia> M.f()\
(1, 1, 2)\
```\
\
With `@macroexpand` the expression expands where `@macroexpand` appears in the code (module `M` in the example). With `macroexpand` the expression expands in the module given as the first argument.\
\
The two-argument form requires at least Julia 1.11.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L232-L274)\
\
**[`Base.@macroexpand1`](https://docs.julialang.org/en/v1/base/base/#Base.@macroexpand1) — Macro**\
\
```julia\
@macroexpand1 [mod,] ex\
```\
\
Non recursive version of [`@macroexpand`](https://docs.julialang.org/en/v1/base/base/#Base.@macroexpand).\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/expr.jl#L282-L286)\
\
**[`Base.code_lowered`](https://docs.julialang.org/en/v1/base/base/#Base.code_lowered) — Function**\
\
```julia\
code_lowered(f, types; generated=true, debuginfo=:default)\
```\
\
Return an array of the lowered forms (IR) for the methods matching the given generic function and type signature.\
\
If `generated` is `false`, the returned `CodeInfo` instances will correspond to fallback implementations. An error is thrown if no fallback implementation exists. If `generated` is `true`, these `CodeInfo` instances will correspond to the method bodies yielded by expanding the generators.\
\
The keyword `debuginfo` controls the amount of code metadata present in the output.\
\
Note that an error will be thrown if `types` are not concrete types when `generated` is `true` and any of the corresponding methods are an `@generated` method.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L3-L18)\
\
**[`Base.code_typed`](https://docs.julialang.org/en/v1/base/base/#Base.code_typed) — Function**\
\
```julia\
code_typed(f, types; kw...)\
```\
\
Returns an array of type-inferred lowered form (IR) for the methods matching the given generic function and type signature.\
\
**Keyword Arguments**\
\
- `optimize::Bool = true`: optional, controls whether additional optimizations, such as inlining, are also applied.\
- `debuginfo::Symbol = :default`: optional, controls the amount of code metadata present in the output, possible options are `:source` or `:none`.\
\
**Internal Keyword Arguments**\
\
This section should be considered internal, and is only for who understands Julia compiler internals.\
\
- `world::UInt = Base.get_world_counter()`: optional, controls the world age to use when looking up methods, use current world age if not specified.\
- `interp::Core.Compiler.AbstractInterpreter = Core.Compiler.NativeInterpreter(world)`: optional, controls the abstract interpreter to use, use the native interpreter if not specified.\
\
**Examples**\
\
One can put the argument types in a tuple to get the corresponding `code_typed`.\
\
```julia\
julia> code_typed(+, (Float64, Float64))\
1-element Vector{Any}:\
 CodeInfo(\
1 ─ %1 = Base.add_float(x, y)::Float64\
└──      return %1\
) => Float64\
\
julia> code_typed((typeof(-), Float64, Float64))\
1-element Vector{Any}:\
 CodeInfo(\
1 ─ %1 = Base.sub_float(x, y)::Float64\
└──      return %1\
) => Float64\
\
julia> code_typed((Type{Int}, UInt8))\
1-element Vector{Any}:\
 CodeInfo(\
1 ─ %1 = Core.zext_int(Core.Int64, x)::Int64\
└──      return %1\
) => Int64\
\
julia> code_typed((Returns{Int64},))\
1-element Vector{Any}:\
 CodeInfo(\
1 ─ %1 =   builtin Base.getfield(obj, :value)::Int64\
└──      return %1\
) => Int64\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/reflection.jl#L196-L252)\
\
**[`Base.precompile`](https://docs.julialang.org/en/v1/base/base/#Base.precompile) — Function**\
\
```julia\
precompile(f, argtypes::Tuple{Vararg{Any}}, m::Method)\
```\
\
Precompile a specific method for the given argument types. This may be used to precompile a different method than the one that would ordinarily be chosen by dispatch, thus mimicking `invoke`.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L4551-L4557)\
\
```julia\
precompile(f, argtypes::Tuple{Vararg{Any}})\
```\
\
Compile the given function `f` for the argument tuple (of types) `argtypes`, but do not execute it.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/loading.jl#L4529-L4533)\
\
**[`Base.jit_total_bytes`](https://docs.julialang.org/en/v1/base/base/#Base.jit_total_bytes) — Function**\
\
```julia\
Base.jit_total_bytes()\
```\
\
Return the total amount (in bytes) allocated by the just-in-time compiler for e.g. native code and data.\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/timing.jl#L147-L152)\
\
## [Meta](https://docs.julialang.org/en/v1/base/base/#Meta)\
\
**[`Base.Meta.quot`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.quot) — Function**\
\
```julia\
Meta.quot(ex)::Expr\
```\
\
Quote expression `ex` to produce an expression with head `quote`. This can for instance be used to represent objects of type `Expr` in the AST. See also the manual section about [QuoteNode](https://docs.julialang.org/en/v1/manual/metaprogramming/#man-quote-node).\
\
**Examples**\
\
```julia-repl\
julia> eval(Meta.quot(:x))\
:x\
\
julia> dump(Meta.quot(:x))\
Expr\
  head: Symbol quote\
  args: Array{Any}((1,))\
    1: Symbol x\
\
julia> eval(Meta.quot(:(1+2)))\
:(1 + 2)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L136-L157)\
\
**[`Base.isexpr`](https://docs.julialang.org/en/v1/base/base/#Base.isexpr) — Function**\
\
```julia\
Meta.isexpr(ex, head[, n])::Bool\
```\
\
Return `true` if `ex` is an `Expr` with the given type `head` and optionally that the argument list is of length `n`. `head` may be a `Symbol` or collection of `Symbol`s. For example, to check that a macro was passed a function call expression, you might use `isexpr(ex, :call)`.\
\
**Examples**\
\
```julia-repl\
julia> ex = :(f(x))\
:(f(x))\
\
julia> Meta.isexpr(ex, :block)\
false\
\
julia> Meta.isexpr(ex, :call)\
true\
\
julia> Meta.isexpr(ex, [:block, :call]) # multiple possible heads\
true\
\
julia> Meta.isexpr(ex, :call, 1)\
false\
\
julia> Meta.isexpr(ex, :call, 2)\
true\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L160-L188)\
\
**[`Base.Meta.isidentifier`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.isidentifier) — Function**\
\
```julia\
 isidentifier(s) -> Bool\
```\
\
Return whether the symbol or string `s` contains characters that are parsed as a valid ordinary identifier (not a binary/unary operator) in Julia code; see also [`Base.isoperator`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.isoperator).\
\
Internally Julia allows any sequence of characters in a `Symbol` (except `\0`s), and macros automatically use variable names containing `#` in order to avoid naming collision with the surrounding code. In order for the parser to recognize a variable, it uses a limited set of characters (greatly extended by Unicode). `isidentifier()` makes it possible to query the parser directly whether a symbol contains valid characters.\
\
**Examples**\
\
```julia-repl\
julia> Meta.isidentifier(:x), Meta.isidentifier("1x")\
(true, false)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L28-L47)\
\
**[`Base.Meta.isoperator`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.isoperator) — Function**\
\
```julia\
isoperator(s::Symbol)\
```\
\
Return `true` if the symbol can be used as an operator, `false` otherwise.\
\
**Examples**\
\
```julia-repl\
julia> Meta.isoperator(:+), Meta.isoperator(:f)\
(true, false)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L62-L72)\
\
**[`Base.Meta.isunaryoperator`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.isunaryoperator) — Function**\
\
```julia\
isunaryoperator(s::Symbol)\
```\
\
Return `true` if the symbol can be used as a unary (prefix) operator, `false` otherwise.\
\
**Examples**\
\
```julia-repl\
julia> Meta.isunaryoperator(:-), Meta.isunaryoperator(:√), Meta.isunaryoperator(:f)\
(true, true, false)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L75-L85)\
\
**[`Base.Meta.isbinaryoperator`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.isbinaryoperator) — Function**\
\
```julia\
isbinaryoperator(s::Symbol)\
```\
\
Return `true` if the symbol can be used as a binary (infix) operator, `false` otherwise.\
\
**Examples**\
\
```julia-repl\
julia> Meta.isbinaryoperator(:-), Meta.isbinaryoperator(:√), Meta.isbinaryoperator(:f)\
(true, false, false)\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L90-L100)\
\
**[`Base.Meta.show_sexpr`](https://docs.julialang.org/en/v1/base/base/#Base.Meta.show_sexpr) — Function**\
\
```julia\
Meta.show_sexpr([io::IO,], ex)\
```\
\
Show expression `ex` as a lisp style S-expression.\
\
**Examples**\
\
```julia-repl\
julia> Meta.show_sexpr(:(f(x, g(y,z))))\
(:call, :f, :x, (:call, :g, :y, :z))\
```\
\
[source](https://github.com/JuliaLang/julia/blob/f7631d187504626452bee31f4609bbd0ffbcad16/base/meta.jl#L220-L230)
