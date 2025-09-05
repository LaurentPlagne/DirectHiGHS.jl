using HiGHS

# It's good practice to define constants that are part of the C API but not exported.
# The user might need to look these up if they are not automatically available.
const kHighsObjSenseMinimize = 1

function solve_simple_lp()
    println("Creating and solving a small LP problem using HiGHS C API...")

    highs = Highs_create()

    # Set HiGHS to be quiet
    Highs_setBoolOptionValue(highs, "log_to_console", false)

    # Define the problem:
    # min x + y
    # s.t. 5 <= x + 2y <= 15
    #      6 <= 3x + 2y
    #      0 <= x <= 4
    #      1 <= y

    # Add two columns (variables x and y)
    # Highs_addCol(model, cost, lower_bound, upper_bound, num_non_zero, indices, values)
    Highs_addCol(highs, 1.0, 0.0, 4.0, 0, C_NULL, C_NULL) # x
    Highs_addCol(highs, 1.0, 1.0, Inf, 0, C_NULL, C_NULL) # y

    # Set objective sense
    Highs_changeObjectiveSense(highs, kHighsObjSenseMinimize)

    # Add rows (constraints)
    # Highs_addRow(model, lower_bound, upper_bound, num_non_zero, indices, values)
    Highs_addRow(highs, 5.0, 15.0, 2, Cint[0, 1], Cdouble[1.0, 2.0]) # x + 2y
    Highs_addRow(highs, 6.0, Inf, 2, Cint[0, 1], Cdouble[3.0, 2.0])   # 3x + 2y

    # Solve the model
    ret = Highs_run(highs)
    if ret != 0
        println("Error running HiGHS solver. Status code: ", ret)
        Highs_destroy(highs)
        return
    end

    # Get the solution
    solution = zeros(Cdouble, 2)
    Highs_getSolution(highs, solution, C_NULL, C_NULL, C_NULL)

    println("\nOptimal solution:")
    println("x = ", solution[1])
    println("y = ", solution[2])

    # Get the objective value
    objective_value = Ref{Cdouble}(0.0)
    Highs_getObjectiveValue(highs, objective_value)
    println("Objective value = ", objective_value[])

    # Clean up
    Highs_destroy(highs)
    println("\nSolver finished and resources released.")
end

# Run the main function
solve_simple_lp()
