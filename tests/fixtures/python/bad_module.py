"""
Mr. Claudit smoke-test fixture — intentionally terrible Python.

Each issue below is tagged with the agent that should catch it and the
ruff/bandit/vulture rule ID that should fire. The smoke-test.sh script
asserts every tagged rule is actually reported by the toolchain.

DO NOT "FIX" THIS FILE — the ugliness is the point.
"""

# Mr. Clean / ruff F401: unused import
import os
import json

# Mr. Clean / ruff F401: unused import from stdlib
from pathlib import Path

# Mr. Shield / bandit B105: hardcoded_password_string
DATABASE_PASSWORD = "admin123"
API_KEY = "sk-1234567890abcdef"


def unused_local_example():
    """Mr. Clean / ruff F841: local variable assigned but never used."""
    x = 42
    y = "never referenced"
    return None


def sql_injection_example(user_id):
    """Mr. Shield / bandit B608: possible SQL injection via string formatting."""
    query = "SELECT * FROM users WHERE id = '%s'" % user_id
    return query


def eval_example(user_input):
    """Mr. Shield / bandit B307: use of eval."""
    result = eval(user_input)
    return result


def exec_example(code):
    """Mr. Shield / bandit B102: use of exec."""
    exec(code)


def comparison_to_none(value):
    """Mr. Clean / ruff E711: comparison to None should use 'is'."""
    if value == None:
        return True
    return False


def never_called_anywhere():
    """Mr. Clean / vulture: dead function, never referenced from anywhere."""
    return "I am unreachable code"


class NeverInstantiated:
    """Mr. Clean / vulture: dead class, never instantiated."""

    def never_called_method(self):
        return "also dead"


def high_complexity(data):
    """Mr. Muscle / ruff C901 (if configured): cyclomatic complexity."""
    if data is None:
        return 0
    if isinstance(data, list):
        if len(data) == 0:
            return 1
        if len(data) == 1:
            return 2
        if len(data) < 10:
            return 3
        if len(data) < 100:
            return 4
        return 5
    if isinstance(data, dict):
        if "key" in data:
            if data["key"] == "value":
                return 6
            return 7
        return 8
    if isinstance(data, str):
        return 9
    return 10
