## scriptsDavid

This is where I run simulations of the HO model in abaqus. It\'s based on scripts Hao gave me, which I had to adjust in order for simulations to be run in parallel using a ``parfor`` loop.

## How to Run

The simulator will only run on certain euclid machines. In addition, some of the Matlab commands I\'ve added is only compatible with more recent version of Matlab. So, I\'m not sure exactly which euclid machines this will run on - I usually used euclid-03, it works there, and with R2020b Matlab. I think we need later than 2019a Matlab to run. Anyway, once you\'re on euclid-03, you can set up to run simulations as follows:

1. Move the ``.cshrc`` file inside this subdirectory to your home directory (for me that is ``/home/pgrad1/2423599d``)

2. Next switch to switch to the (improved) C shell in your terminal by typing ``tcsh``. I don\'t know why, but this is needed.

3. Next thing is to change the directory address at line ``21`` of ``runForwardSimulation.m`` to wherever this file is stored for you. 

Then, a simulation can be run as follows:

`` /maths/MATLAB/R2020b/bin/matlab -r runForwardSimulation``

There are more variables set at the beginning of ``runForwardSimulation.m`` which you will want to change as well:
* **Line 25** - Set the address to the csv/txt file of input parameter configurations
* **Line 28** - Set which geometry you want to run a simulation for
* **Lines 48 - 50** - Can set which exact input parameter configurations from your input file you actually want to run
* **Lines 112 - 118** - Can be changed to run simulations in parallel 

## Problems with my implemetation

The issue with how I\'ve implemented this is that, for each geometry, we have to have two seperate configure files in order for the simulation to run. It would be much better if we could just feed in the geometry coordinates and run a simulation from there. This is what Alan does when he runs simulations.

Because of the above issue, it\'s awkward setting up the simulator to run for different geometries. Currently, I only have HV02 set up to run.

Another issue is the way I have to copy and then delete the configure file for the base geometry for when I want to run simulations in parallel. That\'s what\'s going on with all the delete commands on lines ``242-256`` of ``runForwardSimulation.m``. There must be a better way of doing this.

You\'ll see I have this try-catch statement from lines 197-236. I have this here so that a batch of simulations doesn'\t crash if the simulator has a problem with one material parameter configuration. However, the problem is that by catching all errors like this it makes it hides exactly what the source of the error was.


## Subdirectory Layout

### Folders

``inputData`` - holds txt/csv files of material parameter, Lv pressure and fibre orientation angle configurations for running simulations from

``meshSegmentations`` / ``runDirectories`` - hold configure files necessary for simulations to run

``simulationResults`` - stores simulation results (LV volume, strains etc) as ``.mat`` file

### Files

``runForwardSimulation.m`` - runs a forward simulation, reading in input material parameters, LV pressure and fibre orientation angles from a file inside ``inputData``, and saving results to a ``.mat`` file in ``simulationResults``

``configForwardDirectory.m`` - sets up a configure directory each time you run a simulation from ``runForwardSimulation.m``.

``.cshrc`` - Set'\s up path aliases which the simulator needs. You can exactly what\'s going on by looking inside it.
