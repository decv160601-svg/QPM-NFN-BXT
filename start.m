
%% START -- inicializa IRIS y el generador de reportes
% Correr una vez por sesion de MATLAB, desde la carpeta del proyecto.
% Las rutas son relativas a la ubicacion de este archivo, asi que la carpeta
% funciona en cualquier computadora sin editar nada.

% Carpeta del proyecto (donde vive este start.m)
projdir = fileparts(mfilename('fullpath'));
if isempty(projdir)          % si se corre por seleccion de lineas (F9)
    projdir = pwd;
end
cd(projdir);

% Toolbox IRIS (version usada por el modelo)
irisdir = fullfile(projdir, 'IRIS', 'IRIS_Tbx_20181028');
if ~isfolder(irisdir)
    error('No se encontro IRIS en: %s', irisdir);
end
addpath(irisdir);
irisstartup

% Generador de reportes PDF
addpath(fullfile(projdir, 'IRIS', 'Publish'));

% Carpeta de resultados (se regenera; se puede vaciar sin riesgo)
[~,~,~] = mkdir(fullfile(projdir, 'results'));

clear variables
