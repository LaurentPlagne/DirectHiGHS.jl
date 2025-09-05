using HiGHS, SparseArrays

# It's good practice to define constants that are part of the C API but not exported.
const kHighsObjSenseMinimize = 1
const kHighsMatrixFormatColwise = 1

function solve_simple_lp()
    println("="^50)
    println("Creating and solving a small LP problem using HiGHS C API...")

    highs = Highs_create()

    Highs_setBoolOptionValue(highs, "log_to_console", false)

    # Define the problem: min x + y, s.t. 5 <= x + 2y <= 15, 6 <= 3x + 2y, 0 <= x <= 4, 1 <= y
    Highs_addCol(highs, 1.0, 0.0, 4.0, 0, C_NULL, C_NULL) # x
    Highs_addCol(highs, 1.0, 1.0, Inf, 0, C_NULL, C_NULL) # y
    Highs_changeObjectiveSense(highs, kHighsObjSenseMinimize)
    Highs_addRow(highs, 5.0, 15.0, 2, Cint[0, 1], Cdouble[1.0, 2.0])
    Highs_addRow(highs, 6.0, Inf, 2, Cint[0, 1], Cdouble[3.0, 2.0])

    ret = Highs_run(highs)
    if ret != 0
        println("Error running HiGHS solver. Status code: ", ret)
        Highs_destroy(highs)
        return
    end

    solution = zeros(Cdouble, 2)
    Highs_getSolution(highs, solution, C_NULL, C_NULL, C_NULL)

    println("\nOptimal solution (Simple LP):")
    println("x = ", solution[1])
    println("y = ", solution[2])

    objective_value = Ref{Cdouble}(0.0)
    Highs_getObjectiveValue(highs, objective_value)
    println("Objective value = ", objective_value[])

    Highs_destroy(highs)
    println("\nSolver finished and resources released.")
end

function solve_sparse_lp()
    println("\n" * "="^50)
    println("Creating and solving a 10-variable LP with sparse matrix input...")

    num_col = 10
    num_row = 5

    col_cost = Cdouble[1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
    col_lower = zeros(Cdouble, num_col)
    col_upper = ones(Cdouble, num_col)

    # Constraints: A*x >= b
    # 1. x_1 + x_2 >= 1
    # 2. x_2 + x_3 + x_4 >= 2
    # 3. x_5 + x_6 >= 1
    # 4. x_7 + x_8 + x_9 >= 2
    # 5. x_9 + x_10 >= 1
    row_lower = Cdouble[1, 2, 1, 2, 1]
    row_upper = fill(Inf, num_row)

    # Define the constraint matrix A in COO format (1-based for Julia's sparse function)
    I = [1, 1, 2, 2, 2, 3, 3, 4, 4, 4, 5, 5]
    J = [1, 2, 2, 3, 4, 5, 6, 7, 8, 9, 9, 10]
    V = ones(Cdouble, length(I))
    A_sparse = sparse(I, J, V, num_row, num_col)

    # Extract CSC components for the C API (0-based indices)
    a_start = Cint.(A_sparse.colptr .- 1)
    a_index = Cint.(A_sparse.rowval .- 1)
    a_value = A_sparse.nzval
    num_nz = length(a_value)

    # Prepare arrays for the solution
    col_value = zeros(Cdouble, num_col)
    col_dual = zeros(Cdouble, num_col)
    row_value = zeros(Cdouble, num_row)
    row_dual = zeros(Cdouble, num_row)
    col_basis_status = zeros(Cint, num_col)
    row_basis_status = zeros(Cint, num_row)
    model_status = Ref{Cint}(0)

    # NOTE: The C API documentation lists `Highs_lpCall`, but the exported function from
    # the HiGHS.jl wrapper is `Highs_call`.
    Highs_call(
        num_col, num_row, num_nz, kHighsMatrixFormatColwise,
        kHighsObjSenseMinimize, 0.0, col_cost, col_lower, col_upper,
        row_lower, row_upper, a_start, a_index, a_value,
        col_value, col_dual, row_value, row_dual,
        col_basis_status, row_basis_status, model_status
    )

    println("\nModel status: ", model_status[])
    println("Optimal solution (Sparse LP):")
    for i in 1:num_col
        println("x[", i, "] = ", round(col_value[i], digits=4))
    end

    obj_val = sum(col_cost .* col_value)
    println("Objective value = ", obj_val)

    println("\nSolver finished.")
end


# --- Main execution ---
solve_simple_lp()
solve_sparse_lp()
