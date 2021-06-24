# inputData

Holds the geometry and non-geometry input variables required to run a simulation. Below I explain the formats that are needed for the simulator to actually work:

## Non-Geometry Inputs
 - An example of a non-geometry input file is **testData.txt**. 
 - Each non-geometry input file must have a row of input names.
 - The allowable names are: a,b,af,bf,as,bs,afs,bfs,pressure,alpha_endo,alpha_epi
 - Note that not all of the above are required - suppose you only want to vary four material parametrs: a, b, af and bf. Then, you can have a non-geometry input file with only four columns. The fixed values of the other inputs can then be specified inside ```runForwardSimulation.m```

 ## Geometry Inputs
 - An example of a geometry input file is **lvGeomVectorData.txt**. The first row is HV02, the second is HV08
 - Each Geometry is represented as a vector, of the form $x_1, y_1, z_1, x_2, y_2, z_2, ....., x_N, y_N, z_N$, where $N$ is the number of co-ordinates we have in our discretised LV geometry, usually 5792, and **x** is the vector of all x-coords, with **y** and **z** defined similarly
