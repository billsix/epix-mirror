#!/usr/bin/env python3
"""List functions that a header of include/epix/ declares and libepix.a does not define.

A lead generator, not a proof: it reads the headers with a small scanner (comments
stripped, class scopes tracked by brace depth) and compares each declaration's
qualified name and parameter count with the symbols `nm` reports. It cannot see a
function defined inline further down a header, a template, or a declaration that
differs from every definition only in a parameter's type; read each line it prints.

Run in the container from the repository root, after `make lib`:

    python3 tasks/adhoc/headers-self-contained-and-remove-declared-only-functions/declared_not_defined.py
"""

from __future__ import annotations

import pathlib
import re
import subprocess

REPO: pathlib.Path = pathlib.Path(__file__).resolve().parents[3]
HEADERS: pathlib.Path = REPO / "include" / "epix"
LIBRARY: pathlib.Path = REPO / "build" / "libepix.a"

Signature = tuple[str, int]


def parameter_count(parameters: str) -> int:
    """The number of parameters in a parameter list's text.

    Args:
        parameters (str): the text between a declaration's outer parentheses.

    Returns:
        int: commas at nesting depth zero, plus one; zero for an empty list or `void`.
    """
    if parameters.strip() in ("", "void"):
        return 0
    depth: int = 0
    count: int = 1
    for character in parameters:
        match character:
            case "(" | "<" | "[":
                depth += 1
            case ")" | ">" | "]":
                depth -= 1
            case "," if depth == 0:
                count += 1
            case _:
                pass  # any other character is part of a parameter
    return count


def outer_parentheses(text: str) -> tuple[int, int] | None:
    """Where the first parenthesised group of `text` opens and closes, if it has one."""
    start: int = text.find("(")
    if start == -1:
        return None
    depth: int = 0
    for index in range(start, len(text)):
        if text[index] == "(":
            depth += 1
        elif text[index] == ")":
            depth -= 1
            if depth == 0:
                return start, index
    return None


def defined_signatures() -> set[Signature]:
    """The (qualified name, parameter count) of every function libepix.a defines."""
    listing: str = subprocess.run(
        ["nm", "-C", "--defined-only", str(LIBRARY)],
        check=True,
        capture_output=True,
        text=True,
    ).stdout
    found: set[Signature] = set()
    for line in listing.splitlines():
        # A function returning std::string carries an ABI tag after its name.
        symbol: str = line.partition(" ")[2].partition(" ")[2].replace("[abi:cxx11]", "")
        if not symbol.startswith("ePiX::"):
            continue
        span: tuple[int, int] | None = outer_parentheses(symbol)
        if span is not None:
            name: str = symbol[: span[0]].removeprefix("ePiX::")
            found.add((name, parameter_count(symbol[span[0] + 1 : span[1]])))
    return found


def declared_signatures(header: pathlib.Path) -> list[tuple[Signature, int]]:
    """The functions `header` declares without a body, each with its line number."""
    text: str = re.sub(r"//[^\n]*", "", header.read_text())
    text = re.sub(r"/\*.*?\*/", lambda m: "\n" * m.group().count("\n"), text, flags=re.S)
    declared: list[tuple[Signature, int]] = []
    # (class name, brace depth at which its body opened); other braces only count
    scopes: list[tuple[str, int]] = []
    depth: int = 0
    statement: str = ""
    line: int = 1
    for character in text:
        if character == "\n":
            line += 1
        if character == "{":
            opener: re.Match[str] | None = re.search(
                r"\b(?:class|struct)\s+(\w+)[^;{}()]*$", statement
            )
            depth += 1
            if opener is not None:
                scopes.append((opener.group(1), depth))
            statement = ""
        elif character == "}":
            if scopes and scopes[-1][1] == depth:
                scopes.pop()
            depth -= 1
            statement = ""
        elif character == ";":
            inside_function: bool = depth > (scopes[-1][1] if scopes else 1)
            span: tuple[int, int] | None = outer_parentheses(statement)
            skip: re.Match[str] | None = re.search(
                r"\b(?:typedef|using|friend|return|extern)\b|=\s*(?:0|default|delete)\s*$",
                statement,
            )
            if span is not None and skip is None and not inside_function and depth >= 1:
                head: str = statement[: span[0]].strip()
                named: re.Match[str] | None = re.search(
                    r"(operator\s*(?:\(\)|\[\]|[^\s\w]+|\w+)|~?\w+)$", head
                )
                if named is not None and "=" not in head.replace("operator", ""):
                    name: str = re.sub(r"operator\s+", "operator", named.group(1))
                    owner: str = "".join(f"{scope}::" for scope, _ in scopes)
                    declared.append(
                        (
                            (owner + name, parameter_count(statement[span[0] + 1 : span[1]])),
                            line,
                        )
                    )
            statement = ""
        else:
            statement += character
    return declared


def main() -> int:
    defined: set[Signature] = defined_signatures()
    missing: int = 0
    for header in sorted(HEADERS.glob("*.h")):
        for (name, count), line in declared_signatures(header):
            if (name, count) not in defined:
                missing += 1
                print(f"{header.name}:{line}: {name} ({count} parameters)")
    print(f"{missing} declarations with no definition of that name and parameter count")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
