
"""
Logs the information on stagnation via print statements to user.
"""
function report(x::FloatSD)
    if isunused(x)
        println("Argument `x::`" * typeof(x) * " is unused.")
        println("Please refer to the example test/demo.jl on performing stagnation detection.")
        return nothing
    end

    (threshmin, threshmax) = x.t

    isTotal = threshmin == -1
    isNearTotal = threshmin <= 0 <= threshmax
    isPartial = threshmax > 0

    sev = ""
    cond = ""
    if isPartial && isNearTotal && isTotal
        sev = "total, near-total and partial"
        cond = "u <= " * string(threshmax) * " in a given addition."
    elseif isNearTotal && isTotal
        sev = "total and near-total"
        cond = "u = 0 in a given addition."
    elseif isPartial && isNearTotal
        sev = "near-total and partial"
        cond = "u <= " * string(threshmax) * " and for the smaller addend to be not rounded off completely in a given addition."
    elseif isPartial
        sev = "partial"
        cond = string(threshmin) * " <= " * string(threshmax) * " in a given addition."
    elseif isNearTotal
        sev = "near-total"
        cond = "u = 0 and for the smaller addend to be not rounded off completely in a given addition."
    elseif isTotal
        sev = "total"
        cond = "u = 0 and for the smaller addend to be rounded off completely in a given addition."
    end

    para1_1 = "Detecting " * sev * " stagnation in " * string(x.additions) * ifelse(num_additions(x) == 1, " addition.", " additions.")
    para1_2 = "The condition for " * sev * " absorption is " * cond
    para1_3 = "Accumulator precision: " * string(precision(x)) * " (" * string(typeof(x)) * ")."
    
    para2_1 = "Net stagnation length " * string(diff_absorptions(x)) * (net_absorptions(x) < 0 ? " (round down)." : " (round up).") # todo: fix this if no absorptions occur
    para2_2 = string(x.absorptions_dn) * " negative, " * string(x.absorptions_up) * " positive."
    para2_3 = "Overall stagnation length if ignoring cancellation of rounding directions: " * string(num_absorptions(x)) * "."

    lcite = "See paper: Mantas Mikaitis and William Woolfenden, Analysis and Detection of Stagnation in Floating-Point Summation, 2026."

    para3_1 = "u is the total number of bits which were not shifted off in the addition."
    para3_2 = "Total number of bits processed u = " * string(x.u) * "." 
    para3_3 = "Average (mean) u_i = " * string(x.u/x.additions) * "."

    print("\n--------------- SUMMARY ----------------\n")

    print(para1_1)
    print(" ")
    print(para1_2)
    print(" ")
    print(para1_3)
    println()
    println()

    print(para2_1)
    print(" ")
    print(para2_2)
    print(" ")
    print(para2_3)
    println()

    print("\n-------- PROCESSING OF RESULTS ---------\n")

    print(para3_1)
    print(" ")
    print(para3_2)
    print(" ")
    print(para3_3)
    println()
    println()

    print(lcite)
    println()

    print("\n------------ END OF SUMMARY ------------\n")

    return nothing
end

## report all

# function reportall()
#     V = varinfo() # get all the global variables
#     varnames = [var[1] for var in V.content[1].rows if any(occursin.(["Float64SD", "Float32SD", "Float16SD"], var[3]))]

#     N = names(Main)
#     varnames = [varname for varname in N if (eval(varname))]

#     scalars = [x for x in varnames if eval(Meta.parse(x)) isa Number]
#     arrays = [x for x in varnames if eval(Meta.parse(x)) isa Array]

#     for x in scalars
#         eval(Meta.parse("report("*x*")"))
#     end


# end


function reportall()
    allvars = names(Main)

    vars = [x for x in allvars if (getfield(Main, x) isa Number || getfield(Main, x) isa Array && eltype(getfield(Main, x)) != Symbol)]

    scalars = [x for x in vars if getfield(Main, x) isa FloatSD]
    arrays = [X for X in vars if getfield(Main, X) isa Array && zero(eltype(getfield(Main, X))) isa FloatSD]

    println(" ---------  SCALARS IN GLOBAL SCOPE  --------- ")

    for name in scalars
        arg = getfield(Main, name)
        stags = diff_absorptions(arg)
        adds = arg.additions
        percentage = (round(((stags/max(adds, 1)) * 100); sigdigits = 2))
        (threshmin, threshmax) = arg.t

        print(string(name) * " (" * string(typeof(arg)) * "), ")
        print("stagnation " * string(stags) * " / " * string(adds) * " additions (" * string(percentage) * "%), ")

        isTotal = threshmin == -1
        isNearTotal = threshmin <= 0 <= threshmax
        isPartial = threshmax > 0

        print("bits threshold ")
        if isPartial && isNearTotal && isTotal
            print("0 ≤ u ≤ " * string(threshmax))
        elseif isNearTotal && isTotal
            print("u = 0")
        elseif isPartial && isNearTotal
            print("0 ≤ u ≤ " * string(threshmax))
        elseif isPartial
            print(string(threshmin) * " ≤ u ≤ " * string(threshmax))
        elseif isNearTotal
            print("u = 0")
        elseif isTotal
            print("u = 0")
        end

        print(" (")
        if isPartial && isNearTotal && isTotal
            print("total, near-total, partial")
        elseif isNearTotal && isTotal
            print("total, near-total")
        elseif isPartial && isNearTotal
            print("near-total, partial")
        elseif isPartial
            print("partial")
        elseif isNearTotal
            print("near-total")
        elseif isTotal
            print("total")
        end
        print(")\n")
    end

    println()
    println(" ----------- ARRAYS IN GLOBAL SCOPE  --------- ")

    for name in arrays
        A = getfield(Main, name)

        stags = diff_absorptions.(A)
        adds = getfield.(A, :additions)
        percentage = (round.((stags ./ max.(1, adds)) * 100, sigdigits = 2))
        minpercent = minimum(percentage)
        maxpercent = maximum(percentage)
        avg = round(sum(percentage) / prod(size(percentage)), sigdigits = 2) # arrays vs matrices different dimensions

        # ndims = 1, vector
        # ndims = 2, matrix
        # ndims >= 3, tensor

        print(string(name))
        if ndims(A) == 1
            print(" (Vector{" * string(eltype(A)) * "}, length " * string(length(A)) * "), ")
        elseif ndims(A) == 2
            print(" (Matrix{" * string(eltype(A)) * "}, " * string(size(A, 1)) * "×" * string(size(A, 2)) * "), ")
        else
            print(" (Tensor{" * string(eltype(A)) * ", " * string(ndims(A)) * "}, ")
            for i in 1:ndims(A)-1
                print(string(size(A, i)) * "×")
            end
            print(string(size(A, ndims(A))) * "), ")
        end

        print("stagnation range " * string(minpercent) * "% to " * string(maxpercent) * "%, mean " * string(avg) * "%")
        print("\n")
    end

    println()
    println(" -------------- END OF REPORTALL  ------------ ")

    return nothing
end


function isunused(x::FloatSD)
    return num_additions(x) == x.u == num_absorptions(x) == 0
end


## diagnostic functions 

"""
`num_additions(x::FloatSD)`

Given an accumulator, returns the number of additions observed. 
"""
num_additions(x::FloatSD) = x.additions

"""
`num_absorptions(x::FloatSD)`

Given an accumulator, returns the number of absorptions or equivalently the "stagnation".
"""
num_absorptions(x::FloatSD) = x.absorptions_dn + x.absorptions_up

"""
`net_absorptions(x::FloatSD)`

Given an accumulator, returns the overall number of absorptions not cancelled out, with regard to sign.
Two absorptions in opposite direction are considered to cancel out and are ignored.

For example, if the total count of absorptions is `15`, with `5` rounding up and `10` rounding down, `net_absorptions` will return `5 - 10 = -5`.
If instead `10` absorptions round up and `5` round down, `net_absorptions` will return `10 - 5 = 5`.
"""
function net_absorptions(x::FloatSD)
   absorptions_down::UInt = x.absorptions_dn
   absorptions_up::UInt = x.absorptions_up
   sign_absorption::Int = absorptions_down > absorptions_up ? -1 : 1

   difference = diff2(absorptions_up, absorptions_down)

   return difference <= typemax(Int) ? sign_absorption * Int(difference) : sign_absorption * Int128(difference)
end

diff2(a::UInt, b::UInt) = ifelse(b > a, b - a, a - b)

"""
`diff_absorptions(x::FloatSD)`

Given an accumulator, returns the overall number of absorptions not cancelled out.
Does not return sign to indicate rounding direction.

For example, if the total count of absorptions is `15`, with `5` rounding up and `10` rounding down, `diff_absorptions` will return `abs(5 - 10) = 5`.
"""
function diff_absorptions(x::FloatSD)
    absorptions_down::UInt = x.absorptions_dn
    absorptions_up::UInt = x.absorptions_up

    difference::UInt = diff2(absorptions_up, absorptions_down)

    return difference
end


import Base: show
# want printing of any Float64SD to print the Float64 equivalent

show(io::IO, x::FloatSD) = show(io, x.value)

function show(io::IO, ::MIME"text/plain", x::FloatSD)
    if get(io, :typeinfo, Any) === FloatSD
        print(io, x.value)
    else
        show(io, x.value)
    end
end