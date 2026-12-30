"""Read only the default speaker monitor. Send spectrum levels, never samples."""
import subprocess as sp
import numpy as np
import sys
n=1024
window=np.hanning(n)
bins=np.geomspace(2,500,35).astype(int)
with sp.Popen(['parec','--device=@DEFAULT_MONITOR@','--raw','--format=s16le','--channels=1','--rate=16000','--latency-msec=65'],stdout=sp.PIPE) as stream:
    try:
        while len(data:=stream.stdout.read(n*2))==n*2:
            power=np.abs(np.fft.rfft(np.frombuffer(data,dtype='<i2')*window))/(32768*n/4)
            levels=np.maximum.reduceat(power,bins)[:-1]
            print(np.clip(1+np.log10(levels+1e-6)/3.6,0,1).round(3).tolist(),flush=True)
    finally:
        stream.terminate()
