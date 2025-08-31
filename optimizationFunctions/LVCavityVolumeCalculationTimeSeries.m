function LVV_t = LVCavityVolumeCalculationTimeSeries(options)
%% calculate the LVV volume at different time, it requires time series of displacement fields.

% global options;

workingDir = pwd();

abaqusDir = options.abaqusDir;
%strainData = options.strainData ;

%%%the orginal mesh file
cd(options.abaqusDir_pca);
load(options.abaqus_input_name); 
cd(workingDir);
%%%some updates to the abaqusInputData structure
node_ori = abaqusInputPCAReconstruction.node(:,1:3);
node_ori(:,1) = node_ori(:,1)*abaqusInputPCAReconstruction.scaleTomm;
node_ori(:,2) = node_ori(:,2)*abaqusInputPCAReconstruction.scaleTomm;
node_ori(:,3) = node_ori(:,3)*abaqusInputPCAReconstruction.scaleTomm;

if isfield(abaqusInputPCAReconstruction, 'endoNodes')
  nodeIndex_endo = abaqusInputPCAReconstruction.endoNodes;
else
   disp('abaqusInputPCAReconstruction is not in the right format');
end


%% this is hard coded for now, 9 time points, they are 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8,0.9, 1.0
t = 0.1:0.1:1;
LVV_t = zeros([length(t), 2]);
for i = 1 : length(t)
    abaqus_dis_out_filename = sprintf('abaqus_displacement_%.1f.rpt', t(i));
    [~,vol_t] = LVCavityVolumeCalculation(node_ori, nodeIndex_endo, abaqus_dis_out_filename, abaqusDir);
    LVV_t(i,1) = t(i);
    LVV_t(i,2) = vol_t/1000;
end


