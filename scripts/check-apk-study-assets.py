"""Verify the built app carries the expected offline library, not private uploads."""

from pathlib import Path
import sys
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
PREFIX = 'assets/flutter_assets/assets/'
DATA = {'semester.json', 'plan.json', 'guides.json', 'study-quiz.json', 'worked-practice.json'}
DOWNLOADS = {
    'downloads/bit-year-2-timetable.pdf',
    'downloads/bit-year-2-study-planner.docx',
    'downloads/is274-ooad-revision.pptx',
}

with ZipFile(sys.argv[1]) as apk:
    names = apk.namelist()
    documents = {name for name in names if Path(name).suffix.lower() in {'.pdf', '.doc', '.docx', '.ppt', '.pptx'}}
    if documents != {PREFIX + path for path in DOWNLOADS}:
        sys.exit('Unexpected document payload in StudyDesk APK.')
    for path in sorted({f'data/{name}' for name in DATA} | {'art/launch-horizon.webp', 'art/app-mark.png', 'art/planner.webp'}):
        expected = (ROOT / 'mobile' / 'assets' / path).read_bytes()
        if apk.read(PREFIX + path) != expected:
            sys.exit(f'Stale bundled StudyDesk data: {path}')
    print('Verified curated data, launch art and three generated downloads; no original handout assets.')
