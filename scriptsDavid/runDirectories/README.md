# runDirectories

Stores run directories for running simulations.

If using a PCA or other artificial geometry, use **templateRunDirectory**, by setting "runDirectoryName="templateRunDirectory"" in **runForwardSimulation.m**

If using a real geometry, add the run directory that has been generated for that geometry to this address, and then set "runDirectoryName" to it.

So for example, I have added the directory **HV02** here, and when I want to run a simulation with HV02, I set "runDirectoryName="HV02"" in **runForwardSimulation.m**