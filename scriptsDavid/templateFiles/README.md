# templateFiles

Stores template files common to all simulation runs:

```abaqusInputData.mat```: This is the standard data structure that holds the LV geometry data. This is common to all LV geometries, except for the first 3 columns of the ``.node`` field. These three columns give the euclidean co-ordinates of the discretised geometry, and they are over-written with the required co-ord values every time we run a simulation

```AHALVMeshDivisionPCAReconstructed.mat```: This gives the division of the LV geometry into the AHA sections. For artificial geometries, we use this one all of the time. For real geometries, it is best to use the version of this file in its individual rundirectory. Different real geometries will have slightly different versions of this file, which lead to slightly different results from the simulator.