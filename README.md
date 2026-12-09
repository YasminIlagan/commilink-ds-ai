# CommiLink · Data Science and AI

CommiLink is a freelance commissions app built with Flutter and Supabase. This branch adds
two demonstration screens to the existing app.

| Course | Deliverable | In-app demonstration |
| --- | --- | --- |
| Data Science | [Fiverr and Online Labour Index analysis](ds/README.md) | Market Insights |
| Artificial Intelligence | [A* Project Planner documentation](ai/README.md) and [benchmark results](ai/experiments/results.md) | Project Planner |

## Run the API

From the repository root, create a virtual environment and install the service dependencies.
The checked-in catalog and insights files are enough to run the demo.

```bash
python3 -m venv .venv
source .venv/bin/activate
python -m pip install fastapi uvicorn pytest
python -m pytest -q ai/tests
python -m uvicorn api.main:app --host 127.0.0.1 --port 8000
```

Open [the API docs](http://localhost:8000/docs) to try `GET /insights`, `GET /steps`, and
`POST /plan`. The planner guide includes the example request and a saved response.

## Run the Flutter demo

The checked-in `pubspec.lock` requires Flutter 3.47 or later. Start an Android Studio
emulator, then run these commands from a second terminal.

```bash
flutter pub get
flutter run --dart-define=DS_AI_URL=http://10.0.2.2:8000
```

On a physical Android device, put it on the same Wi-Fi as the laptop. Bind Uvicorn to the
laptop's LAN IP and substitute that address for `10.0.2.2` in the Flutter command.

Sign in using an authorized CommiLink account. Use the drawer to open **Market Insights**
or **Project Planner**. Market Insights can display its bundled data if the Python service
is unavailable. Project Planner calls the running API and returns sample Fiverr packages.

## Reproduce the notebooks

Follow the [Data Science guide](ds/README.md) for raw data sources, checksums, and setup.
The [AI guide](ai/README.md) documents the frozen request set and how to rerun the benchmark.
