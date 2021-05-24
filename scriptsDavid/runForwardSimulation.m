%% Initially prepared by Hao Gao
tic

%%%% The aim of this file is to wrap the LV_Sim matlab file into a function
%%%% There are 4 Sections:

%    Section 1 sets the directories and other constants
%    Section 2 reads in the input variable configuration file
%    Section 3 runs the simulator
%    Section 4 saves the results

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 1: Set constants
%% Set variables/directories that do not
%% change for simulation iteration
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Set the directory path to the folder "LVModelSimulator"
lvmsDirectory = '/home/pgrad1/2423599d/LVModelSimulator/';
homeDirectory = [lvmsDirectory 'scriptsDavid/'];

% Input data address
inputDataAddress = [homeDirectory 'inputData/sobolDataTable.txt'];

% Set the patient ID we want to run the simulations for
patientID = 'HV02';

% Set the folder we want the simulator input-output results to be saved to
saveResultsDirectory = [homeDirectory 'simulationResults/' patientID];

% create results directory if it doesn't exist
if ~exist(saveResultsDirectory, 'dir')
    mkdir(saveResultsDirectory);
end

% Set how many CPUs to run each Abaqus Simulation with
cpuCountAbaqus = 6; 

% Set how many CPUs to run in Matlab
cpuCountMatlab = 5; 

 % set the number of outputs we are returning
OUTPUTS_COUNT = 147;

% how many different sobol parameter configurations to run
sobolDataStartIndex = 1;
sobolDataToRun = 1;
sobolDataEndIndex = sobolDataToRun + sobolDataStartIndex - 1;
% set name of file with results
simulatorResultsFileName = [saveResultsDirectory, '/simResults-', patientID, '-', num2str(sobolDataStartIndex), '-', num2str(sobolDataEndIndex), '-', date, '.mat'];

disp(simulatorResultsFileName)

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


% Set the fiber angle in the sheet direction (this doesn't change)
a_sheet = 45.0*pi/180; 

% Note the original endo and epi fibre directions were as follows:
%a_fibre_endo = -60.0*pi/180; %% negative in the endocardium
%a_fibre_epi = 90.0*pi/180; %% positive in the epicardium

% The original end-diastolic pressure loading was as follows:
%pres = 8.0; % (mmHg)z

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 2: READ IN SOBOL DATA
%% Read in the 11 dimensional sobol sequence
%% data that covers the 11 input variables
%% of interest.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% we assume data is in csv file
sobolData = readtable(inputDataAddress);
inputParamNames = sobolData.Properties.VariableNames;

% these are the original parameter values for HV01
paramValues1 = [0.18, 2.6, 3.34, 2.73, 0.69, 1.11, ...
               0.31, 2.58, 8.0, ...
			   -60.0, 90.0, ];

% extract indices of input configurations we want to run
paramInputs = sobolData{sobolDataStartIndex:sobolDataEndIndex,:};

% create matrix to hold the 75 simulator outputs for each parameter configuration
numberParamConfigurations = size(paramInputs,1);
outputResults = zeros(numberParamConfigurations, OUTPUTS_COUNT);

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 3: RUN ABAQUS
%% Run a simulation for each parameter configuration
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Setup matlab parallel session
% clust = parcluster;
% clust.NumWorkers = cpuCountMatlab;
% parpool(cpuCountMatlab);

%% now run the simulator for each parameter configuration
% parfor i = 1 : numberParamConfigurations
for i = 1 : numberParamConfigurations  

	cd(homeDirectory)

	%configForwardDirectoryNoFunction;
	[abaqusDir, ...
     abaqusDir_pca, ... 
     abaqusDir_preMesh, ...
     FiberGenerationDir, ...
	 strain_index_1, ...
	 strain_index_24, ...
	 options] = configForwardDirectory(patientID, i, cpuCountAbaqus, lvmsDirectory, homeDirectory)	
	 
	%% extract material parameter values from paramInputs
	A = paramInputs(i, 1);
	B = paramInputs(i, 2);
	Af = paramInputs(i, 3);
	Bf = paramInputs(i, 4);
	As = paramInputs(i, 5);
	Bs = paramInputs(i, 6);
	Afs = paramInputs(i, 7);
	Bfs = paramInputs(i, 8);
    
    % extract end-diastolic pressure from paramInputs
	pres = paramInputs(i, 9);

    % finally, extract two inputs to LDRB fibre generation algorithm
	a_fibre_endo = paramInputs(i,10)*pi/180; 
	a_fibre_epi = paramInputs(i, 11)*pi/180; 
	
	% Display iteration number so we can see how far we are progressing
	disp(i)
     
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
                %% this function output is same as pcaReconstructionUsing5EigenVectors
                copyAbaqusMeshFileAsReconstruction(abaqusDir_pca, abaqusDir_preMesh, true); %true means outputing the mesh file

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
    %a = g
    if runAbaqus 

       try
          %% calling one forward simulation with provided 8 unknown parameters and pressure value 
        
	       [LVVolumeAba, strainAbaTotal,strainComparison, SuccessB] = ...
                 Sim_LVPassiveForwardSimulationMatPres(A,   B, ...
                                                       Af,  Bf, ...
                                                       As,  Bs, ...
                                                       Afs, Bfs, ...
                                                       pres, ...
				                                       options, ...
                                                       postprocess_only); % false meaning running abaqus forward simulaiton, 
													                     % otherwise only post-processing
               
               [LAshorten, apical_twist]=long_axial_shortening_twist_calculation(strainComparison.dis, options);		
       
          %% Save Volume, strains and other outputs of interest
           ResLVVol = LVVolumeAba;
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
	       
		   %% write Results to outputResults matrix for later access after the loop
		   outputResults(i,:) = [ResLVVol,  ResLongaxis_shortening, ResApex_twisting, ...
					             ResLVStrain', ResLVStrain_radial',  ResLVStrain_longi', ...
								 ResLVStrain_shear_c_r', ResLVStrain_shear_c_l',  ResLVStrain_shear_r_l'];
           disp(outputResults(i,:)')

      catch
          disp(['Problem with simulation ', num2str(i)])
	      outputResults(i,:) = zeros(1,OUTPUTS_COUNT);   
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
        %simulatorResults = array2table([paramInputs, outputResults]);
        %save(simulatorResultsFileName, 'simulatorResults')
   end		

end 

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%% SECTION 4: SAVE RESULTS
%% Save 11 dimensional input and 75 dimensional
%% outputs together
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% concatenate inputs and outputs into a matrix, and then convert to a table
% so that the columns can be named
simulatorResults = array2table([paramInputs, outputResults]);

% create vector of names for the 75 outputs
outputNames = ["Vol", "LA_Shortening", "Apex_Twist", "C1", "C2", "C3", "C4", ...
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
               "r_l1", "r_l2", "r_l3", "r_l4", "r_l5", "r_l6", "r_l7", ...
               "r_l8", "r_l9", "r_l10", "r_l11", "r_l12", "r_l13", "r_l14", ...
               "r_l15", "r_l16", "r_l17", "r_l18", "r_l19", "r_l20", "r_l21", ...
               "r_l22", "r_l23", "r_l24"];

% concatenate the input and output names into one cell string		   
resultsColumnNames = cellstr([inputParamNames, outputNames]);

% write as column names of simulatorResults
simulatorResults.Properties.VariableNames = resultsColumnNames;
  
% save input-output results to results directory		
save(simulatorResultsFileName, 'simulatorResults')

timer = toc;
disp('time is')
disp(toc)
cd(homeDirectory)
exit
