"""Validate transfer, pilot and audio parity before comparing frame times."""
from pathlib import Path
import json
import sys

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/'music-ready'))
from factors import trial


def compare(root):
    baseline=None
    states={}
    rows={}
    for label in ('main1','worker1','worker2','main2'):
        lines=(root/(label+'.log')).read_text().splitlines()
        result,=[json.loads(s[9:]) for s in lines if s.startswith('BBRESULT ')]
        assert result['variant']==label[:-1] and result['requests']==51
        metrics,shape,samples=trial(root,'both',label)
        if baseline is None: baseline=shape
        assert shape==baseline
        for tick,values in samples.items():
            assert states.setdefault(tick,values)==values
        def timestamp(key):
            value,=[int(s.split()[0]) for s in lines if ' '+key in s]
            return value
        metrics['fetch_s']=(timestamp('BBFETCH 1 ')-timestamp('BBMARK coin-ready'))/1000
        print('coin to pack ready s',metrics['fetch_s'],'relative to play s',(timestamp('BBFETCH 1 ')-timestamp('BBMARK playing'))/1000)
        rows[label]=metrics
    for metric in rows['main1']:
        print(metric,'worker minus main',*[round(rows['worker'+i][metric]-rows['main'+i][metric],2)
                                          for i in ('1','2')])


if __name__=='__main__':
    compare(Path(sys.argv[1]))
