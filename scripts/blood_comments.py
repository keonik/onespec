#!/usr/bin/env python3
"""Prints every comment in the repository's .blood files, one JSON object a line, in the shape
`ast-grep scan --json=stream` uses. ast-grep has no Blood grammar.

    python3 -I scripts/blood_comments.py

A file it cannot follow to the end is an error, not a lower count.
"""
import json
import re
import subprocess
import sys

RAW = re.compile(r'r(#*)"')
CHARACTER = re.compile(r"'(\\u\{[0-9a-fA-F]+\}|\\x[0-9a-fA-F]{2}|\\.|[^\\'\n])'")
WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")


class Unfinished(Exception):
    pass


def string_end(text, at, found):
    quote = '"""' if text.startswith('"""', at) else '"'
    opened, at = at, at + len(quote)
    while at < len(text):
        if text.startswith(quote, at):
            return at + len(quote)
        if text[at] == "\\" or text.startswith("$$", at):
            at += 2
        elif text.startswith("${", at):
            at = code_end(text, at + 2, found, nested=True)
        else:
            at += 1
    raise Unfinished(opened)


def code_end(text, at, found, nested=False):
    opened, depth = at, 0
    while at < len(text):
        raw, character, word = RAW.match(text, at), CHARACTER.match(text, at), WORD.match(text, at)
        if text.startswith("//", at):
            end = text.find("\n", at)
            end = len(text) if end < 0 else end
            found.append((at, text[at:end]))
            at = end
        elif raw:
            close = '"' + raw[1]
            end = text.find(close, raw.end())
            if end < 0:
                raise Unfinished(at)
            at = end + len(close)
        elif text[at] == '"':
            at = string_end(text, at, found)
        elif character:
            at = character.end()
        elif word:
            at = word.end()
        else:
            if nested and text[at] == "}" and depth == 0:
                return at + 1
            depth += {"{": 1, "}": -1}.get(text[at], 0)
            at += 1
    if nested:
        raise Unfinished(opened)
    return at


def comments(text):
    found = []
    code_end(text, 0, found)
    return [(text.count("\n", 0, at) + 1, comment) for at, comment in found]


def main():
    listed = subprocess.run(["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard", "--deduplicate", "*.blood"],
                            capture_output=True, text=True, check=True).stdout
    for file in filter(None, listed.split("\0")):
        try:
            with open(file, encoding="utf-8", newline="") as f:
                text = f.read()
        except FileNotFoundError:
            continue
        try:
            for line, comment in comments(text):
                print(json.dumps({"file": file, "range": {"start": {"line": line - 1}}, "text": comment.rstrip("\r")}))
        except Unfinished as error:
            line = text.count("\n", 0, error.args[0]) + 1
            sys.exit(f"{file}:{line}: a string here has no end; comments cannot be counted")


if __name__ == "__main__":
    main()
