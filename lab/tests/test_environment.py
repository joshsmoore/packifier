"""001/AC-6: the lab's environment runs on Python 3.12 with every dependency."""

import importlib
import sys

import pytest

DEPENDENCIES = ["networkx", "igraph", "leidenalg", "hdbscan", "numpy", "pandas", "yaml"]


@pytest.mark.parametrize("module", DEPENDENCIES)
def test_001_AC_6_imports_every_dependency(module: str) -> None:
    assert importlib.import_module(module) is not None


def test_001_AC_6_runs_on_python_3_12() -> None:
    assert sys.version_info[:2] == (3, 12)
