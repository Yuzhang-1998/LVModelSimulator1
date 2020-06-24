clear all; close all; clc;

load LV_mean;

total_nodes = length(LV_mean)/3;
N_endo = total_nodes/2;

for i = 1 : N_endo
    nodes_x(i) =  LV_mean( (i-1)*3 + 1);
    nodes_y(i) =  LV_mean( (i-1)*3 + 2);
    nodes_z(i) =  LV_mean( (i-1)*3 + 3);    
end

DT =  DelaunayTri(nodes_x',nodes_y',nodes_z');
[~, vol_endo] = convexHull(DT);


for i = 1 : N_endo
    nodes_x(i) =  LV_mean( (i-1+N_endo)*3 + 1);
    nodes_y(i) =  LV_mean( (i-1+N_endo)*3 + 2);
    nodes_z(i) =  LV_mean( (i-1+N_endo)*3 + 3);    
end

DT =  DelaunayTri(nodes_x',nodes_y',nodes_z');
[~, vol_epi] = convexHull(DT);
