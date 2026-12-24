import json,struct,numpy as np
CT={5126:np.float32,5125:np.uint32,5123:np.uint16,5121:np.uint8}
NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def load(path):
    b=open(path,'rb').read()
    l=struct.unpack('<I',b[12:16])[0]
    j=json.loads(b[20:20+l])
    o=20+l
    bl=struct.unpack('<I',b[o:o+4])[0]
    binb=b[o+8:o+8+bl]
    return j,binb
def acc(j,binb,i):
    a=j['accessors'][i]; bv=j['bufferViews'][a['bufferView']]
    dt=CT[a['componentType']]; n=NC[a['type']]
    off=bv.get('byteOffset',0)+a.get('byteOffset',0)
    stride=bv.get('byteStride',0)
    cnt=a['count']
    if stride and stride!=n*np.dtype(dt).itemsize:
        raw=np.frombuffer(binb,dtype=np.uint8,count=stride*cnt,offset=off).reshape(cnt,stride)
        arr=raw[:,:n*np.dtype(dt).itemsize].copy().view(dt).reshape(cnt,n)
    else:
        arr=np.frombuffer(binb,dtype=dt,count=cnt*n,offset=off).reshape(cnt,n).copy()
    if a.get('normalized'): arr=arr.astype(np.float32)/np.iinfo(dt).max
    return arr
