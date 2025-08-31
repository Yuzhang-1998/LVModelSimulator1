from odbAccess import *
from abaqusConstants import *
from odbMaterial import *
from odbSection import *
#from Numeric import *

#
#myOdb = openOdb(path='LVpassive.odb')
myOdb = openOdb(path='heartLVmainG3F60S45P08.odb')
#
#   root assembly
#
myAssembly = myOdb.rootAssembly
#
#   part instances 
#
# creat variables that refer to the first two steps
secondStep = myOdb.steps['Step-1']

# extract all frames 
frames = secondStep.frames
print len(frames) 


# extract displacement at 0.1, 0.2, ..., 1.0
for i in range(10):
    t = (i+1)*0.1 # time
    for j in range(len(frames)):
        frame_temp  = frames[j]
        frame_time_t = frame_temp.frameValue
        if abs(frame_time_t-t) <0.001:
            print "the frame is ", j, "at time: ", t
            
            print "output the displacement field at time: ", t
            displacement2 = frame_temp.fieldOutputs['U']
            fieldValues=displacement2.values
            outfilename="abaqus_displacement_"+ str(t) +".dat"
            outfile=open(outfilename,'w')
            for v in fieldValues:
                outfile.write('%d\t%6.4f\t%6.4f\t%6.4f \n' % (v.nodeLabel, v.data[0], v.data[1],v.data[2]))
            outfile.close()	
            
            break 
            
print 'displacement outputed'
myOdb.close()
            
