$env:OPENBLAS_NUM_THREADS=2
$env:PYTHONDONTWRITEBYTECODE='1'
$env:TEMP=(Resolve-Path work/tests/faune6).Path
$env:TMP=$env:TEMP
$env:BLENDER_USER_RESOURCES=$env:TEMP
& 'C:/Program Files/Blender Foundation/Blender 5.2/blender.exe' -b --factory-startup --threads 3 --python-exit-code 1 --python work/faune6/atelier.py -- @args
