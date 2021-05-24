
alias icc /maths/intel/bin/icc
alias icpc /maths/intel/bin/icc
alias ifort /maths/intel/bin/ifort -132 -O3
 
setenv IFC_LIB_PATH /maths/intel/fce/bin:IFC_LIB_PATH
source /maths/intel/bin/ifortvars.csh intel64
source /maths/intel/bin/iccvars.csh intel64
source /maths/intel/bin/compilervars.csh intel64

