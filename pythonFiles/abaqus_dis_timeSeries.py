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
# the spaces are kept in order to be consistent with old version in which only the last step is outputed
#
#
#
#
#
#
#
#
outfilename="abaqus_displacement.dat"
outfile=open(outfilename,'w')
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
            outfilename_t="abaqus_displacement_"+ str(t) +".rpt"
            outfile_t=open(outfilename_t,'w')
            for v in fieldValues:
                outfile_t.write('%d\t%6.4f\t%6.4f\t%6.4f \n' % (v.nodeLabel, v.data[0], v.data[1],v.data[2]))
            outfile_t.close()	
            
            break 
 
#output the last frame
frame2 = secondStep.frames[-1]
displacement2 = frame2.fieldOutputs['U']
fieldValues=displacement2.values
for v in fieldValues:
	outfile.write('%d\t%6.4f\t%6.4f\t%6.4f \n' % (v.nodeLabel, v.data[0], v.data[1],v.data[2]))
outfile.close()	
       
print 'displacement outputed'
myOdb.close()
            
