final: prev: let
  customOverrides = _pyFinal: pyPrev:
    {
      # FIXME: drop once nixpkgs fixes pytest for opentelemetry-instrumentation-* (broken in cdaea04),
      # blocking chromadb and open-webui.
      opentelemetry-instrumentation-fastapi = pyPrev.opentelemetry-instrumentation-fastapi.overridePythonAttrs {
        doCheck = false;
      };
      opentelemetry-instrumentation-sqlalchemy = pyPrev.opentelemetry-instrumentation-sqlalchemy.overridePythonAttrs {
        doCheck = false;
      };
      # FIXME: drop once chromadb replaces item._nodeid with item.nodeid for pytest 9.2+
      chromadb = pyPrev.chromadb.overridePythonAttrs {
        doCheck = false;
      };
      # FIXME: drop once semgrep relaxes tomli~=2.4.0 for tomli 2.5.0
      semgrep = pyPrev.semgrep.overridePythonAttrs (old: {
        pythonRelaxDeps = (old.pythonRelaxDeps or []) ++ ["tomli"];
        doCheck = false;
      });
      # FIXME: drop once nixpkgs sets dontCheckPythonMetadata on lrcalc-python
      # (PyPI metadata name is lrcalc, not lrcalc-python)
      lrcalc-python = pyPrev.lrcalc-python.overridePythonAttrs {
        dontCheckPythonMetadata = true;
      };
    }
    // (import ./angr.nix final _pyFinal pyPrev);
in {
  customPythonOverrides = customOverrides;
  python3 = prev.python3.override {packageOverrides = customOverrides;};
  python3Packages = final.python3.pkgs;
  customPython3Packages = prev.python3Packages.overrideScope customOverrides;
  customPython313 = prev.python313.override {packageOverrides = customOverrides;};
  customPython313Packages = final.customPython313.pkgs;
  pythonPackagesExtensions =
    prev.pythonPackagesExtensions
    ++ [
      (_pyFinal: pyPrev:
        if pyPrev.pythonOlder "3.13"
        then {
          # FIXME: drop once sphinx or python312 users update; tests/conftest.py calls
          # sys._is_gil_enabled() which was added in Python 3.13
          sphinx = pyPrev.sphinx.overridePythonAttrs {
            doCheck = false;
          };
          # FIXME: temporary skip while python312 misses cache behind the sphinx override
          mypy = pyPrev.mypy.overridePythonAttrs {doCheck = false;};
          cattrs = pyPrev.cattrs.overridePythonAttrs {doCheck = false;};
          chardet = pyPrev.chardet.overridePythonAttrs {doCheck = false;};
          sqlalchemy = pyPrev.sqlalchemy.overridePythonAttrs {doCheck = false;};
          django = pyPrev.django.overridePythonAttrs {doCheck = false;};
        }
        else {})
    ];
}
