%% Initially prepared by Hao Gao
clear all; close all; clc;
%% Adjusted by David Dalton, July 2021
%% Adjustments made to allow for parallel
%% simulations to be run, and to allow for
%% simulations to be run with a set of 
%% LV Geometry coordinates, rather than
%% an entire mesh segmentation directory

% we keep track of how long the script takes to run
tic

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%
%%%% This script allows you to run simulations of the passive
%%%% displacement of an LV geometry under the HO law, using Abaqus

%%%% The script is divided into 8 Sections:

%    Section 1: Specifies some important settings for the simulator
%    Section 2: Sets up the directories needed for the simulator to run
%    Section 3: Specifies some other misc. settings - these shouldn't have to be changed
%    Section 4: Specify some reference values for the non-geometry inputs to the simulator
%    Section 5: Load non-geometry inputs from external .txt file
%    Section 6: Runs the simulator
%    Section 7: Saves the results

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%


%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 1: SET CONSTANTS
%% Set the values of various inputs the 
%% simulator, that will depend on what
%% purpose your are running simulations
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Set whether to fix the LV geometry for each simulation
FIXED_LV_GEOM = false;
% Set the row index of the fixed geometry you want to run inside "inputGeometryDataFile"
fixedLVGeomRowIndex = 1;

% Set whether you want to run simulatiosn with manually fixed 
% non-geometry inputs, (e.g. material parameters), or whether 
% you want to read in these inputs from an external file
FIXED_INPUT_VARIABLES = false;

% Note on the above: 
% if "FIXED_INPUT_VARIABLES=true", you can set these values 
% in Section AAA below.
% Otherwise, if "FIXED_INPUT_VARIABLES=false", you need to have
% a .txt file saved with the values you want the simulatiosn run with,
% You set the address of this file in the next section inside the
% variable "inputVariableDataFile"

% if FIXED_INPUT_VARIABLES=true, you first can set how many simulations
% you want to run from "inputVariableDataFile":
sobolDataToRun = 10;
% then you can set what index you want to start counting at:
sobolDataStartIndex = 1;

% so for example, if you wanted to run 10 simulations, starting from row 50
% in "inputVariableDataFile", you can set "sobolDataToRun=10" and
% "sobolDataStartIndex=50"

% Set how many CPUs to run each Abaqus Simulation with
cpuCountAbaqus = 2; 
% Set how many CPUs to run in Matlab
cpuCountMatlab = 10; 

% Note on the above - if you are running a large batch of simulations,
% it is quicker to put "cpuCountAbaqus" to be low, and "cpuCountMatlab" higher
% So, for example, if you have 30 CPU cores available, it will be quicker to 
% set cpuCountAbaqus=1 and cpuCountMatlab=30, or cpuCountAbaqus=2 and cpuCountMatlab=15 
% that to set cpuCountAbaqus=30 and cpuCountMatlab=1

% The reason for the above is that the marginal time gains made using additional 
% abaqus CPU cores is \textit{sub-linear}, eg, running with cpuCountAbaqus=30
% is less than twice as fast as running with cpuCountAbaqus=15

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 2: Setup Directories
%% Set the addresses to various directories
%% required to run the simulator
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Set the path to where this script "runForwardSimulation.m" is saved
homeDirectory = [pwd() '/'];

% Set the path to the directory one folder up from where this script is
cd ..
lvmsDirectory = [pwd() '/'];

% Set path to where template files are saved (e.g. AbaqusInputData.dat)
templateMeshDir = [homeDirectory 'templateFiles/']

% Location of file with non-geometry input variables
% Note, this file will be ignored if "FIXED_INPUT_VARIABLES=true" above
inputVariableDataFile = [homeDirectory 'inputData/sobolDataTable.txt'];

% Location of file with geometry input coords
inputGeometryDataFile = [homeDirectory 'inputData/lvGeomVectorData.txt'];

% Note on the format of the geometries - they must be laid out as row vectors,
% in format x1, y1, z1, x2, y2, z2, ... , xN, yN, zN, where N is the number of
% nodes in the mest representation, around 5792 for us

% Set the name of the template runDirectory we want to used
% if using artificial geometries, use "templateRunDirectory"
% if using a real geometry, paste that geometry's runDirectory into 
% the "runDirectories" folder, then set the name below, for example
% as how I have done with HV02 commented out below
%runDirectoryName = 'templateRunDirectory';
runDirectoryName = 'HV02'

% Set the folder we want the simulator input-output results to be saved to
saveResultsDirectory = [homeDirectory 'simulationResults/' runDirectoryName];

% create results directory if it doesn't exist
if ~exist(saveResultsDirectory, 'dir')
    mkdir(saveResultsDirectory);
end

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% Section 3: SETUP OTHER MISC INPUTS
%% We shouldn't have to change anything
%% much here
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

 % set the number of outputs we are returning
OUTPUTS_COUNT = 147;

% how many different sobol parameter configurations to run
sobolDataEndIndex = sobolDataToRun + sobolDataStartIndex - 1;
% set name of file with results
simulatorResultsFileName = [saveResultsDirectory, '/simResults-', runDirectoryName, '-', num2str(sobolDataStartIndex), '-', num2str(sobolDataEndIndex), '-', date, '.mat'];

%% that part is for debugging, should not be changed once the model is setup
%% properly, for most of runs keep the following two variables false.
postprocess_only = 0;
regenerate_fibre = 1;
runAbaqus = 1;

geometry_ready = 0; %% already have the geometry, first run this needs to be 0
wall_thickness_calculated = 0; %% if only need to regenerate the fibre, 
                        %% and the geometry is the same, which means we do not need to recalcualte the 
                        %% the wall thickness again, just resue it in DsitanceMain_HexMesh function
                        %% 0 for frist run

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 4: SET UP REFERENCE VARIABLE INPUT VALUES
%% Define some reference values for the
%% non-geometry inputs to the simulator:
%%
%%    I: the material parameter values
%%    II: the end-diastolic LV Cavity Pressure
%%    III: the input values to the LDRB fibre generation algorithm
%% 
%% NOTE: These will be over-written with the 
%% values inside "inputVariableDataFile" if 
%% FIXED_INPUT_VARIABLES is set to true
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Set the 8 material input parameter values
A = 0.18;
B = 2.6;
Af = 3.34;
Bf = 2.73;
As = 0.69;
Bs = 1.11;
Afs = 0.31;
Bfs = 2.58;

% a, af, as, afs in kPa units above
% (the b parameters are dimensionless quantities)

% Set the end-diastolic LV Cavity pressure (mmHg)
pres = 8;

% Set the fiber angle in the endo / epi sheet directions (radians)
a_fibre_endo = -60.0; %% negative in the endocardium
a_fibre_epi = 90.0; %% positive in the epicardium
a_sheet = 45.0*pi/180; 

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 5: READ In Non-Geometry Input Data
%% If running simulations from input variables
%% given in "inputVariableDataFile" (which
%% will happen if FIXED_INPUT_VARIABLES=false), we read in these
%% values in this section
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% if non-geom inputs aren't fixed, we read them in here

% if non-geom inputs aren't fixed, we read them in here
inputParamNames = {'a', 'b', 'af', 'bf', 'as', 'bs', 'afs', 'bfs', 'pressure', 'alpha_endo', 'alpha_epi'};

if ~FIXED_INPUT_VARIABLES
    % we assume data is in csv file
    sobolData = readtable(inputVariableDataFile);
    sobolData = sobolData(sobolDataStartIndex:sobolDataEndIndex,:);
    sobolInputParamNames = sobolData.Properties.VariableNames;
    
    paramInputs = (zeros(sobolDataToRun, 11));
    %paramInputs.Properties.VariableNames = inputParamNames;

        if any(ismember(sobolInputParamNames, {'a'}))
             paramInputs(:,1) = sobolData.a;
        else
            paramInputs(:,1) = A;
        end
        if any(ismember(sobolInputParamNames, {'b'}))
             paramInputs(:,2) = sobolData.b;
        else
            paramInputs(:,2) = B;
        end        
        if any(ismember(sobolInputParamNames, {'af'}))
             paramInputs(:,3) = sobolData.af;
        else
            paramInputs(:,3) = Af;
        end
        if any(ismember(sobolInputParamNames, {'bf'}))
             paramInputs(:,4) = sobolData.bf;
        else
            paramInputs(:,4) = Bf;
        end
        if any(ismember(sobolInputParamNames, {'as'}))
             paramInputs(:,5) = sobolData.as;
        else
            paramInputs(:,5) = As;
        end
        if any(ismember(sobolInputParamNames, {'bs'}))
             paramInputs(:,6) = sobolData.bs;
        else
            paramInputs(:,6) = Bs;
        end
        if any(ismember(sobolInputParamNames, {'afs'}))
             paramInputs(:,7) = sobolData.afs;
        else
            paramInputs(:,7) = Afs;
        end
        if any(ismember(sobolInputParamNames, {'bfs'}))
             paramInputs(:,8) = sobolData.bfs;
        else
            paramInputs(:,8) = Bfs;
        end
        if any(ismember(sobolInputParamNames, {'pressure'}))
             paramInputs(:,9) = sobolData.pressure;
        else
            paramInputs(:,9) = pres;
        end
        if any(ismember(sobolInputParamNames, {'alpha_endo'}))
             paramInputs(:,10) = sobolData.alpha_endo;
        else
            paramInputs(:,10) =  a_fibre_endo;
        end
        if any(ismember(sobolInputParamNames, {'alpha_epi'}))
            paramInputs(:,11) = sobolData.alpha_epi;
        else
            paramInputs(:,11) = a_fibre_epi;
        end
        
        paramInputs = array2table(paramInputs);
        paramInputs.Properties.VariableNames = inputParamNames;
   
else
    numberParamConfigurations = 1;
    % if non-geom inputs are fixed, we put the fixed values into a dummy table here
    paramInputs = table(A,B, Af, Bf, As, Bs, Afs, Bfs, pres, a_fibre_endo, a_fibre_epi);
    paramInputs.Properties.VariableNames = inputParamNames;
end

numberParamConfigurations = size(paramInputs,1);
% OriLVVol=zeros(numberParamConfigurations, 1);
outputResults = zeros(numberParamConfigurations, OUTPUTS_COUNT);
Resdis = zeros(numberParamConfigurations,17376);
% OriLVVol=zeros(numberParamConfigurations,1);
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 6: RUN ABAQUS
%%
%% Run a simulation for each parameter configuration
%% of interest
%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%%% UNCOMMENT THE BELOW TO RUN SIMULATIONS IN PARALLEL

% Setup matlab parallel session
clust = parcluster;
clust.NumWorkers = cpuCountMatlab;
parpool(cpuCountMatlab);

parfor i = 1 : numberParamConfigurations
%              str_msg = sprintf('running from CPU %d', i);
%              disp(str_msg)
% 
    
    % Here we set up a temporary directory in /runDirectories for simulation workings to be written to
    % This directory is then deleted below before the next iteration begins
	cd(homeDirectory)
	[abaqusDir, ...
     abaqusDir_pca, ... 
     FiberGenerationDir, ...
	 strain_index_1, ...
	 strain_index_24, ...
	 options] = configForwardDirectory(runDirectoryName, cpuCountAbaqus, lvmsDirectory, homeDirectory, i, fixedLVGeomRowIndex)	
	 
	%%% Here we extract non-geometry input variables
    %%% from the paramInputs file
    A = paramInputs{i,1};
    B = paramInputs{i,2};
    Af = paramInputs{i,3};
    Bf = paramInputs{i,4};
    As = 0.69;
    Bs = 1.11;
    Afs = 0.31;
    Bfs = 2.58;
    a_fibre_endo = -60.0; %% negative in the endocardium
    a_fibre_epi = 90.0; %% positive in the epicardium
    a_sheet = 45.0*pi/180; 
%     As = paramInputs{i,5};
%     Bs = paramInputs{i,6};
%     Afs = paramInputs{i,7};
%     Bfs = paramInputs{i,8};
    %pres = paramInputs{i,9};
    pres = 8;
%     a_fibre_endo = paramInputs{i,10}*pi/180;
%     a_fibre_epi = paramInputs{i,11}*pi/180;
	
	% Display iteration number so we can see how far we are progressing
% 	disp(['Simulation number: ' num2str(i)])
%     
%     % Comment/Uncomment the below if needed
%     disp(['A ' num2str(A)])
%     disp(['B ' num2str(B)])
%     disp(['Af ' num2str(Af)])
%     disp(['Bf ' num2str(Bf)])
%     disp(['As ' num2str(As)])
%     disp(['Bs ' num2str(Bs)])
%     disp(['Afs ' num2str(Afs)])
%     disp(['Bfs ' num2str(Bfs)])
%     disp(['pres ' num2str(pres)])
%     disp(['a_fibre_endo ' num2str(a_fibre_endo)])
%     disp(['a_fibre_epi ' num2str(a_fibre_epi)])
    
    
    if ~FIXED_LV_GEOM
        geomReadIndex = sobolDataStartIndex + i - 1;
    else 
        geomReadIndex = fixedLVGeomRowIndex;     
    end
     
%     disp(['Loading LV geometry ' num2str(geomReadIndex)])
%     lvGeomCoords_i = transpose(reshape(dlmread(inputGeometryDataFile, ',',1,0), [3, 5792]));
    lvGeomCoords_i = transpose(reshape(readmatrix(inputGeometryDataFile, 'Range', [num2str(geomReadIndex) ':' num2str(geomReadIndex)]), [3, 5792]));
%     disp(lvGeomCoords_i(1:5,:))
%     disp(lvGeomCoords_i(1:5,:))
    
	 % if postpress_only, we don't run the simulator, we instead just post_process simulation
	 % results that have already been generated
     if ~postprocess_only  

        if regenerate_fibre
            
            if ~geometry_ready %% decide whether to reuse the same LV geometry derived from original one layer mesh
                %% this will save one layer mesh in abaqusDir_pca
                %% input: abaqusInput, hard coded inside
                %% output: abaqusInputPCAReconstructionOneLayer, hard coded inside
                disp('preparing LV mesh begins .......');

                %% copy the original abaqusnInputData into abaqusInputPCAReconstructionOneLayler, no changes to the mesh
                %% this function output is same as pcaReconstru bctionUsing5EigenVectors
                
                copyAbaqusMeshFileAsReconstruction_COORDS_READ(abaqusDir_pca, templateMeshDir, true, lvGeomCoords_i); %true means outputing the mesh file

                %% output a fine mesh whcih can be used for abaqus simulation 
                %% input  : abaqusInputPCAReconstrucitonOneLayer, hard coded inside 
                %% output : abaqusInputPCAReconstruction.mat and LVMeshAba.inp
                NLayers = 10;
                abaqusInputPCAReconstruction = LVMeshAddNLayers(NLayers, abaqusDir_pca);
                disp('preparing LV mesh ends .......');
            else
                disp('\n the LV geometry is already prepared in the result folder with 10 layers of mesh\n');
                
            end

            disp('Generating fibre begins .......');  
            %% output the formate into abaqus formate and also generate the fibre direction
            %% abaqusDir_pca and FiberGenerationDir are subfolders inside abaqusDir
            %% abaqusDir needs to set up in the configure file
            %% input: abaquInputPCAReconstruction
            LV_WholeMesh_abaqusFilePreparation(abaqusDir_pca,abaqusDir);
            %% then the fibre generation
            LV_WholeMesh_FibreGeneration(a_fibre_endo, a_fibre_epi, a_sheet, ...
                                          wall_thickness_calculated, ...
                                          abaqusDir_pca,FiberGenerationDir,abaqusDir);
            %% the above two functions will generate two differen files 
            %% file 1: mesh file in abaqusDir folder
            %% file 2: fibre direction, in abaqusDir folder
            disp('Generating fibre ends ........'); 
        end
     end
    
    if runAbaqus 
        disp('Abaqus in the process')

        try
          %% calling one forward simulation with provided 8 unknown parameters and pressure value 
        
	       [LVVolumeAba,strainAbaTotal,strainComparison, SuccessB] = ...
                 Sim_LVPassiveForwardSimulationMatPres_LOCAL_OPTIONS(A, B, Af,  Bf, ...
                                                                     As, Bs, Afs, Bfs, ...
                                                                     pres, ...
				                                                     options, ...
                                                                     postprocess_only); % false meaning running abaqus forward simulaiton, 
													                                    % otherwise only post-processing
               
               [LAshorten, apical_twist]=long_axial_shortening_twist_calculation_LOCAL_OPTIONS(strainComparison.dis, options);		
       
          %% Save Volume, strains and other outputs of interest
           ResLVVol = LVVolumeAba;
           OriLVVol(i,1)=strainComparison.LVVolumeOri
	       ResLVStrain = strainComparison.strainAbaTotalOnEachSlice(strain_index_1:strain_index_24);
	       ResLVStrain_radial = strainComparison.strainDataAbaqusOnEachSlices_radial(strain_index_1:strain_index_24);
	       ResLVStrain_longi = strainComparison.strainDataAbaqusOnEachSlices_longi(strain_index_1:strain_index_24);
		   
		   %% shear strain components, c means circumferential, r means radial and l means longitudinal
           %% shear strain uses the early-diastole as the reference configuration
           ResLVStrain_shear_c_r = strainComparison.strainDataAbaqusOnEachSlices_shear_c_r(strain_index_1:strain_index_24);
           ResLVStrain_shear_c_l = strainComparison.strainDataAbaqusOnEachSlices_shear_c_l(strain_index_1:strain_index_24);
           ResLVStrain_shear_r_l = strainComparison.strainDataAbaqusOnEachSlices_shear_r_l(strain_index_1:strain_index_24);
	   	   
	       ResLongaxis_shortening = LAshorten.long_axis_shortening;
	       ResApex_twisting = apical_twist.apical_twist_angle;
           
           %% displacements are stored in strainComparison.dis
            workingDir = pwd();
            cd(abaqusDir_pca)
            abaqus_mesh = load('abaqusInputDataFibreGeneration.mat');
            nodeMat = abaqus_mesh.abaqusInputData.node;
            elemMat = abaqus_mesh.abaqusInputData.elem;
            cd(workingDir)



            cd(abaqusDir_pca)
            abaqus_mesh_geo = load('abaqusInputPCAReconstructionOneLayer.mat');
            nodeMat_geo = abaqus_mesh_geo.abaqusInputPCAReconstructionOneLayler.node;
            elemMat_geo = abaqus_mesh_geo.abaqusInputPCAReconstructionOneLayler.elem;
            cd(workingDir)
            
            x_10layer = nodeMat(:,2);
            y_10layer = nodeMat(:,3);
            z_10layer = nodeMat(:,4);

            geo_dis=zeros([size(nodeMat_geo,1), 3]);
%             OriLVVol(i)=strainComparison.LVVolumeOri;


             for v = 1:length(nodeMat_geo)
                 
                  dis_t = (x_10layer - nodeMat_geo(v,1)*10).^2 + (y_10layer - nodeMat_geo(v,2)*10).^2 + (z_10layer - nodeMat_geo(v,3)*10).^2;
                  %% 
                  dis_t = dis_t.^0.5;


                k=find(dis_t == min(dis_t));
                geo_dis(v,1:3)=strainComparison.dis(k, 1:3);
             end
             geo_dis=array2table(geo_dis);
             geo_dis=stack(geo_dis,1:3);
             geo_dis = geo_dis{:,2}';
             Resdis(i,:) = geo_dis;
             
             str_msg = sprintf('report from CPU %d', i);
             disp(str_msg)
%              disp(Resdis(i,1))

	       
		   %% write Results to outputResults matrix for later access after the loop
		   outputResults(i,:) = [ ResLVVol,  ResLongaxis_shortening, ResApex_twisting, ...
					             ResLVStrain', ResLVStrain_radial',  ResLVStrain_longi', ...
								 ResLVStrain_shear_c_r', ResLVStrain_shear_c_l',  ResLVStrain_shear_r_l'];
           disp(outputResults(i,:)')

        catch      
          disp(['PROBLEM WITH SIMULATION: ', num2str(i)]) 
        end        

   end
	
   try
         
        disp('deleting starting now')
		
        % now we delete the directory "abaqusDir" which we created in "configForwardDirectory" above
        cd([abaqusDir '/pca_reconstruction/Results_fiber_60_45'])
        disp(pwd())

        delete *
        cd ..
        rmdir('Results_fiber_60_45');
        delete *
        cd ..
        rmdir('pca_reconstruction');
        delete *
        cd ..
        rmdir(abaqusDir);
   catch
	disp('error deleting folders')
%         simulatorResults = array2table([paramInputs, outputResults]);
%         save(simulatorResultsFileName, 'simulatorResults')
   end		

end 
delete(gcp('nocreate'))
% csvwrite('Resdis2.csv',Resdis);
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 7: SAVE RESULTS
%% Save input variables and 75 dimensional
%% outputs together
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% concatenate inputs and outputs into a matrix, and then convert to a table
% so that the columns can be named
simulatorResults = array2table([paramInputs{:,:}, outputResults]);

% create vector of names for the 75 outputs
outputNames = ["Vol", "LA_Shortening", "Apex_Twist", "C1", "C2", "C3", "C4",...
               "C5", "C6", "C7", "C8", "C9", "C10", "C11", "C12", "C13", ...
			   "C14", "C15", "C16", "C17", "C18", "C19", "C20", "C21", "C22", ...
			   "C23", "C24", "R1", "R2", "R3", "R4", "R5", "R6", "R7", ...
			   "R8", "R9", "R10", "R11", "R12", "R13", "R14", "R15", "R16", ...
   			   "R17", "R18", "R19", "R20","R21", "R22", "R23", "R24", ...
			   "L1", "L2", "L3", "L4","L5", "L6", "L7", "L8", "L9", "L10", ...
			   "L11", "L12", "L13", "L14","L15", "L16", "L17", "L18", ...
			   "L19", "L20", "L21", "L22","L23", "L24", ...
			   "c_r1", "c_r2", "c_r3", "c_r4", "c_r5", "c_r6", "c_r7", ...
			   "c_r8", "c_r9", "c_r10", "c_r11", "c_r12", "c_r13", "c_r14", ...
			   "c_r15", "c_r16", "c_r17", "c_r18", "c_r19", "c_r20", "c_r21", ...
			   "c_r22", "c_r23", "c_r24", "c_l1", "c_l2", "c_l3", "c_l4", ...
               "c_l5", "c_l6", "c_l7", "c_l8", "c_l9", "c_l10", "c_l11", ...
               "c_l12", "c_l13", "c_l14", "c_l15", "c_l16", "c_l17", ...
               "c_l18", "c_l19", "c_l20", "c_l21", "c_l22", "c_l23", "c_l24", ...
               "r_l", "r_l2", "r_l3", "r_l4", "r_l5", "r_l6", "r_l7", ...
               "r_l8", "r_l9", "r_l10", "r_l11", "r_l12", "r_l13", "r_l14", ...
               "r_l15", "r_l16", "r_l17", "r_l18", "r_l19", "r_l20", "r_l21", ...
               "r_l22", "r_l23", "r_l24"];

% concatenate the input and output names into one cell string		   
resultsColumnNames = cellstr([inputParamNames, outputNames]);

% write as column names of simulatorResults
simulatorResults.Properties.VariableNames = resultsColumnNames;
  
% save input-output results to results directory		
save(simulatorResultsFileName, 'simulatorResults')

% exit script
finalTime = toc;
disp(['Script Execution Time: ' num2str(finalTime)])
cd(homeDirectory)
%exit
toc