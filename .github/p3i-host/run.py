#!/usr/bin/env python3
import argparse, json, os, sys, subprocess
from pathlib import Path
tmp=Path(os.environ["RUNNER_TEMP"])
f=tmp/'p3i-fixtures'
k=f/'kernel'
ass=['--ass-include',tmp/'ass/include','--ass-library',tmp/'ass/lib/libass.so']
conf={
  'active-area-l5-override':['--kernel-source',k/'drivers/amlogic/media/enhancement/amdolby_vision/amdolby_vision.c'],
  'dv-bypass-stop':['--kernel-source',k],
  'hdr10-metadata-limits':['--kernel-root',k],
  'aml-fps-measurement':['--kernel-root',k],
  'live-l5-subtitle-suppression':['--kernel-root',k],
  'avi-seek-rejection':['--ffmpeg-source',f/'ffmpeg-source'],
  'bd-menu-navigation':['--libbluray-include',f/'bluray/include'],
  'cec-tv-volume':['--cec-include','/usr/include/libcec'],
  'detector-rpc':['--dependency-include',f/'fmt/include','--dependency-include','/usr/include','--schema-builder',f/'bin/JsonSchemaBuilder'],
  'libass-owned-output':ass,
  'subtitle-pixel-edges':ass, 'subtitle-placement-estimate':ass, 'subtitle-text-integration':ass,
  'subtitle-percentage-format':['--fmt-include',f/'fmt/include'],
  'detected-border-infolabels':['--fmt-include',f/'fmt/include'],
  'pcm-layouts':['--ffmpeg-include',tmp/'ffmpeg/include']
}
tests=sorted(p.stem[5:] for p in Path('tools').glob('test-*.py'))
assert not set(conf)-set(tests),set(conf)-set(tests)
config=tmp/'host.json'
config.write_text(json.dumps(conf,default=str))
name=sys.argv[1]
out=tmp/'p3i-results'
if name=='baseline':
    tests=sorted(set(t for p in (tmp/'prior').rglob('summary.json') for t,result in json.loads(p.read_text()).items() if result['status'] in ('FAIL','BLOCKED')))
    if not tests:
        print('No failed or blocked tests to compare')
        sys.exit(0)
else:
    tests=tests[int(name)::8]
print('P3i tests',len(tests),', '.join(tests),flush=True)
result=subprocess.run(['python3','tools/run-p3i-tests.py','--config',str(config),'--output',str(out),'--jobs','4','--only',*tests])
if (out/'summary.json').is_file():
    report=json.loads((out/'summary.json').read_text())
    assert set(tests)==set(report)
    for t,record in report.items():
        if record['status'] in ('FAIL','BLOCKED'):
            print(t,record)
            print((out/t/'test.log').read_text(errors='replace')[-1500:])
sys.exit(result.returncode)
