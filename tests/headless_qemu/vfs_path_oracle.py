#!/usr/bin/env python3
"""Independent host oracle for VFS path and UTF-8 edge vectors.

The oracle intentionally does not import or mirror the C simulator code.  It
implements the documented path rules directly (byte limit 255, component limit
63, root-anchored parent traversal cannot escape above '/', repeated slashes and
'.' collapse) and uses Python's strict UTF-8 decoder to independently judge the
malformed byte corpus in fs/fs_selftest.c.  It then asserts that every C
selftest table row agrees with that independent oracle.
"""

import ast
import re
import sys
import unicodedata
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SELFTEST = ROOT / "fs" / "fs_selftest.c"
UNICODE_POLICY = ROOT / "fs" / "unicode_policy_table.h"
MAX_NAME = 64
MAX_PATH = 256
MAX_DEPTH = 32

# Independent host implementation of the documented VFS canonical-Unicode
# policy.  This deliberately does not import tools/gen_unicode_policy.py or
# trust the generated C table: Python's unicodedata decides membership and
# the C table is audited against these ranges separately.
_UNICODE_REJECT_CATEGORIES = frozenset(
    {"Cc", "Cf", "Cs", "Co", "Cn", "Zl", "Zp"}
)
_HANGUL_JAMO_RANGES = ((0x1100, 0x11FF), (0xA960, 0xA97F), (0xD7B0, 0xD7FF))
_ORACLE_REJECT_RANGES = None


def oracle_codepoint_rejected(cp: int) -> bool:
    """Return whether canonical VFS policy rejects this code point."""
    if cp < 0 or cp > 0x10FFFF or 0xD800 <= cp <= 0xDFFF:
        return True
    ch = chr(cp)
    category = unicodedata.category(ch)
    if category[0] == "M" or category in _UNICODE_REJECT_CATEGORIES:
        return True
    if unicodedata.normalize("NFC", ch) != ch:
        return True
    return any(first <= cp <= last for first, last in _HANGUL_JAMO_RANGES)


def oracle_reject_ranges():
    """Build the independent reject range table over the whole code space."""
    global _ORACLE_REJECT_RANGES
    if _ORACLE_REJECT_RANGES is not None:
        return _ORACLE_REJECT_RANGES
    ranges = []
    for cp in range(0x110000):
        if not oracle_codepoint_rejected(cp):
            continue
        if ranges and cp == ranges[-1][1] + 1:
            ranges[-1] = (ranges[-1][0], cp)
        else:
            ranges.append((cp, cp))
    _ORACLE_REJECT_RANGES = tuple(ranges)
    return _ORACLE_REJECT_RANGES


def oracle_range_rejected(cp: int) -> bool:
    """Binary-search the independent range oracle for a code point."""
    if cp < 0 or cp > 0x10FFFF:
        return True
    ranges = oracle_reject_ranges()
    low = 0
    high = len(ranges)
    while low < high:
        mid = (low + high) // 2
        first, last = ranges[mid]
        if cp < first:
            high = mid
        elif cp > last:
            low = mid + 1
        else:
            return True
    return False


_C_SIMPLE_ESCAPES = {
    "a": 0x07,
    "b": 0x08,
    "f": 0x0C,
    "n": 0x0A,
    "r": 0x0D,
    "t": 0x09,
    "v": 0x0B,
    "\\": 0x5C,
    "'": 0x27,
    '"': 0x22,
    "?": 0x3F,
}


def c_string_bytes(raw: str) -> bytes:
    """Decode the body of a C string literal into its exact byte sequence.

    This is deliberately independent of Python's string-literal parser.  C
    escape rules differ: octal escapes consume at most three digits, hex
    escapes consume *all* following hex digits, backslash-newline is a line
    continuation, and unsupported escapes are a hard error.
    """
    out = bytearray()
    index = 0
    length = len(raw)
    while index < length:
        ch = raw[index]
        if ch == "\\":
            index += 1
            if index >= length:
                raise AssertionError(f"trailing backslash in C literal: {raw!r}")
            esc = raw[index]
            if esc == "\r":
                if index + 1 < length and raw[index + 1] == "\n":
                    index += 2
                else:
                    index += 1
                continue
            if esc == "\n":
                index += 1
                continue
            if esc in _C_SIMPLE_ESCAPES:
                out.append(_C_SIMPLE_ESCAPES[esc])
                index += 1
                continue
            if esc in "01234567":
                value = 0
                digits = 0
                while (index < length and digits < 3 and
                       raw[index] in "01234567"):
                    value = (value << 3) | int(raw[index], 8)
                    index += 1
                    digits += 1
                if value > 0xFF:
                    raise AssertionError(
                        f"octal escape out of byte range in C literal: {raw!r}"
                    )
                out.append(value)
                continue
            if esc == "x":
                index += 1
                start = index
                value = 0
                while index < length and raw[index] in "0123456789abcdefABCDEF":
                    value = (value << 4) | int(raw[index], 16)
                    if value > 0xFF:
                        raise AssertionError(
                            f"hex escape out of byte range in C literal: {raw!r}"
                        )
                    index += 1
                if index == start:
                    raise AssertionError(
                        f"hex escape requires digits in C literal: {raw!r}"
                    )
                out.append(value)
                continue
            # Reject unsupported escapes (for example GNU \e or C++ \u/\U).
            raise AssertionError(f"unsupported C escape \\{esc} in {raw!r}")
        if ch in "\r\n":
            raise AssertionError(f"unescaped newline in C literal: {raw!r}")
        out.extend(ch.encode("utf-8"))
        index += 1
    return bytes(out)


def c_bytes(raw: str) -> bytes:
    return c_string_bytes(raw)


def _fnv1a32(data: bytes, seed: int = 2166136261) -> int:
    value = seed
    for byte in data:
        value ^= byte
        value = (value * 16777619) & 0xFFFFFFFF
    return value


def _mix_u32le(h: int, value: int) -> int:
    h = _fnv1a32(int(value & 0xFFFFFFFF).to_bytes(4, "little"), h)
    return h


def oracle_utf8_valid(raw: bytes) -> bool:
    """Strict UTF-8 + canonical Unicode acceptance, independent from C."""
    try:
        text = raw.decode("utf-8", "strict")
    except UnicodeDecodeError:
        return False
    for ch in text:
        cp = ord(ch)
        if oracle_range_rejected(cp) or oracle_codepoint_rejected(cp):
            return False
    return True


def oracle_normalize(raw: bytes):
    """Return (accepted, normalized_path_bytes)."""
    if len(raw) == 0:
        return False, b""
    if len(raw) >= MAX_PATH:
        return False, b""
    if not oracle_utf8_valid(raw):
        return False, b""
    text = raw.decode("utf-8", "strict")
    if not text.startswith("/"):
        text = "/" + text
    stack = []
    for part in text.split("/"):
        if part == "" or part == ".":
            continue
        if part == "..":
            if not stack:
                return False, b""
            stack.pop()
            continue
        if len(part.encode("utf-8")) >= MAX_NAME:
            return False, b""
        if len(stack) >= MAX_DEPTH:
            return False, b""
        stack.append(part)
    out = ("/" + "/".join(stack)) if stack else "/"
    encoded = out.encode("utf-8")
    if len(encoded) >= MAX_PATH:
        return False, b""
    return True, encoded


C_LITERAL = r'"((?:\\\r\n|\\[\s\S]|[^"\\])*)"'


def parse_path_table(source: str):
    pattern = re.compile(
        r'VFS_PATH_CASE\(\s*' + C_LITERAL + r'\s*,\s*'
        r'(?:0|' + C_LITERAL + r')\s*,\s*([01])\s*\)'
    )
    rows = []
    for match in pattern.finditer(source):
        raw = c_bytes(match.group(1))
        expected = c_bytes(match.group(2)) if match.group(2) is not None else b""
        accepted = match.group(3) == "1"
        rows.append((raw, expected, accepted))
    return rows


def parse_bad_utf8_table(source: str):
    pattern = re.compile(r'VFS_BAD_UTF8_CASE\(\s*' + C_LITERAL + r'\s*\)')
    return [c_bytes(match.group(1)) for match in pattern.finditer(source)]


def check_literal_decoder():
    assert c_string_bytes(r"\x41") == b"A"
    assert c_string_bytes(r"\x41Z") == b"AZ"
    assert c_string_bytes(r"\xC3\xA9") == "é".encode("utf-8")
    assert c_string_bytes(r"\1012") == b"A2"
    assert c_string_bytes("a\\\nb") == b"ab"
    assert c_string_bytes("a\\\r\nb") == b"ab"
    assert c_string_bytes(r"caf\303\251") == "café".encode("utf-8")
    assert c_string_bytes("é") == "é".encode("utf-8")
    for bad in (r"\u0041", r"\U00000041", r"\e", r"\8", r"\x", r"\x100", "a\\"):
        try:
            c_string_bytes(bad)
        except AssertionError:
            pass
        else:
            raise AssertionError(f"C literal decoder accepted unsupported escape: {bad!r}")


def table_marker(source: str):
    paths = parse_path_table(_extract_c_table(source, "vfs_path_edge_cases"))
    bad_cases = parse_bad_utf8_table(_extract_c_table(source, "vfs_bad_utf8_cases"))
    path_hash = 2166136261
    for raw, expected, accepted in paths:
        # Mirror the runtime marker: hash actual return codes and actual
        # normalized output bytes, not the static accepted bit alone.
        rc = 0 if accepted else -1
        actual = expected if accepted else b""
        path_hash = _fnv1a32(bytes([1 if accepted else 0]), path_hash)
        path_hash = _mix_u32le(path_hash, rc)
        path_hash = _mix_u32le(path_hash, rc)
        path_hash = _mix_u32le(path_hash, len(raw))
        path_hash = _fnv1a32(raw, path_hash)
        for value in (actual, actual):
            path_hash = _mix_u32le(path_hash, len(value))
            if value:
                path_hash = _fnv1a32(value, path_hash)
        path_hash = _mix_u32le(path_hash, len(expected))
        if expected:
            path_hash = _fnv1a32(expected, path_hash)
    bad_hash = 2166136261
    for raw in bad_cases:
        bad_hash = _fnv1a32(b"\x02", bad_hash)
        bad_hash = _mix_u32le(bad_hash, len(raw))
        bad_hash = _fnv1a32(raw, bad_hash)
    return (
        "RBOS_L5_VFS_TABLE_EXEC_OK "
        f"PATH_ROWS={len(paths)} PATH_CHECKSUM={path_hash} "
        f"BAD_ROWS={len(bad_cases)} BAD_CHECKSUM={bad_hash}"
    )


def check_explicit_vectors():
    check_literal_decoder()
    # Adversarial path vectors called out in review.
    explicit_paths = {
        b"/a/../../b": (False, b""),
        b"..": (False, b""),
        b"/..": (False, b""),
        b"//..": (False, b""),
        b"/a/companion/..": (True, b"/a"),
        b"/a/../..": (False, b""),
        b"/a/b/..": (True, b"/a"),
        b"/a/b/../..": (True, b"/"),
        b"//a///b//": (True, b"/a/b"),
        b"///": (True, b"/"),
        b"/a/./b/../c": (True, b"/a/c"),
    }
    for raw, expected in explicit_paths.items():
        got = oracle_normalize(raw)
        if got != expected:
            raise AssertionError(
                f"path oracle self-check failed for {raw!r}: {got!r} != {expected!r}"
            )

    # Exact boundary checks, including byte lengths (not character lengths).
    name63 = b"a" * (MAX_NAME - 1)
    name64 = name63 + b"a"
    assert oracle_normalize(b"/" + name63) == (True, b"/" + name63)
    assert oracle_normalize(b"/" + name64) == (False, b"")
    path255 = b"/" + name63 + b"/" + name63 + b"/" + name63 + b"/" + (b"b" * 62)
    path256 = path255 + b"a"
    assert len(path255) == 255 and len(path256) == 256
    assert oracle_normalize(path255) == (True, path255)
    assert oracle_normalize(path256) == (False, b"")

    # Unterminated fixed-buffer boundary names are a C representation concern;
    # independently require that the maximum accepted name has no room for a
    # NUL terminator and that a 64-byte payload must be rejected.
    assert MAX_NAME == 64 and MAX_PATH == 256
    assert len(name63) + 1 == MAX_NAME
    assert len(name64) + 1 > MAX_NAME
    assert len(path255) + 1 == MAX_PATH
    assert len(path256) + 1 > MAX_PATH

    # Independent canonical Unicode policy vectors: NFC accepted; NFD,
    # combining marks, singleton decompositions, Hangul Jamo and format
    # controls rejected.
    valid_unicode_paths = {
        b"/caf\xc3\xa9": b"/caf\xc3\xa9",
        b"/\xea\xb0\x80": b"/\xea\xb0\x80",
        b"/\xed\x95\x9c": b"/\xed\x95\x9c",
    }
    for raw, expected in valid_unicode_paths.items():
        if not oracle_utf8_valid(raw):
            raise AssertionError(f"Unicode oracle rejected canonical NFC {raw!r}")
        if oracle_normalize(raw) != (True, expected):
            raise AssertionError(f"path oracle mishandled canonical NFC {raw!r}")
    rejected_unicode_paths = [
        b"/cafe\xcc\x81",              # NFD e + combining acute
        b"/a\xcc\x81",                 # combining acute
        b"/\xe2\x84\xa6",              # OHM SIGN singleton NFC alias
        b"/\xe2\x84\xab",              # ANGSTROM SIGN singleton alias
        b"/\xe2\x84\xaa",              # KELVIN SIGN singleton alias
        b"/\xe1\x84\x80\xe1\x85\xa1",  # Hangul Jamo L+V
        b"/\xea\xa5\xa0",              # Hangul Jamo Extended-A
        b"/\xed\x9e\xb0",              # Hangul Jamo Extended-B
        b"/x\xc2\xady",                # soft hyphen (Cf)
        b"/x\xe2\x80\x8by",             # zero width space (Cf)
        b"/x\xe2\x80\x8dy",             # zero width joiner (Cf)
        b"/x\xef\xbb\xbfy",             # BOM (Cf)
        b"/x\xe2\x80\xaey",             # RLO bidi control (Cf)
        b"/x\xe2\x80\xa8y",             # line separator (Zl)
        b"/x\xe2\x81\xa6y",             # isolate control (Cf)
        b"/x\xc2\x85y",                # C1 NEL control (Cc)
    ]
    for raw in rejected_unicode_paths:
        if oracle_utf8_valid(raw) or oracle_normalize(raw)[0]:
            raise AssertionError(f"Unicode oracle accepted non-canonical {raw!r}")
    for cp in (0x0301, 0x034F, 0x0903, 0x2126, 0x212B, 0x212A,
               0x1100, 0x1161, 0xA960, 0xD7B0, 0x00AD, 0x200B,
               0x200D, 0x2060, 0xFEFF, 0xE000, 0xFFFE):
        if not oracle_codepoint_rejected(cp) or not oracle_range_rejected(cp):
            raise AssertionError(f"range oracle missed rejected U+{cp:04X}")
    for cp in (0x0041, 0x00E9, 0xAC00, 0xD7A3, 0x1F600):
        if oracle_codepoint_rejected(cp) or oracle_range_rejected(cp):
            raise AssertionError(f"range oracle wrongly rejected U+{cp:04X}")

    malformed = [
        b"\xc0\xaf",          # overlong '/'
        b"\xc1\xbf",          # overlong
        b"\xe0\x80\xaf",      # overlong
        b"\xf0\x80\x80\xaf",  # overlong
        b"\xed\xa0\x80",      # surrogate U+D800
        b"\xf4\x90\x80\x80",  # > U+10FFFF
        b"\xf5\x80\x80\x80",  # > U+10FFFF
        b"\x80",              # lone continuation
        b"\xbf",
        b"\xc2",              # truncated at path end
        b"\xe0\xa0",
        b"\xf0\x90\x80",
        b"ok\xe2\x82",        # truncated after valid prefix at path end
    ]
    for raw in malformed:
        if oracle_utf8_valid(raw):
            raise AssertionError(f"UTF-8 oracle accepted malformed {raw!r}")
        if oracle_normalize(raw)[0]:
            raise AssertionError(f"path oracle accepted malformed {raw!r}")


def _scan_balanced(text, open_index, opener="{", closer="}"):
    """Return the balanced block starting at open_index, ignoring comments/strings."""
    if open_index < 0 or open_index >= len(text) or text[open_index] != opener:
        raise AssertionError("internal oracle block scan error")
    depth = 0
    index = open_index
    state = "normal"
    while index < len(text):
        ch = text[index]
        nxt = text[index + 1] if index + 1 < len(text) else ""
        if state == "normal":
            if ch == "/" and nxt == "/":
                state = "line"
                index += 2
                continue
            if ch == "/" and nxt == "*":
                state = "block"
                index += 2
                continue
            if ch == '"':
                state = "string"
            elif ch == "'":
                state = "char"
            elif ch == opener:
                depth += 1
            elif ch == closer:
                depth -= 1
                if depth == 0:
                    return text[open_index:index + 1]
        elif state == "line":
            if ch == "\n":
                state = "normal"
        elif state == "block":
            if ch == "*" and nxt == "/":
                state = "normal"
                index += 2
                continue
        elif state == "string":
            if ch == "\\":
                index += 2
                continue
            if ch == '"':
                state = "normal"
        elif state == "char":
            if ch == "\\":
                index += 2
                continue
            if ch == "'":
                state = "normal"
        index += 1
    raise AssertionError("unterminated block while scanning C source")


def strip_c_comments(text: str) -> str:
    out = []
    index = 0
    length = len(text)
    state = "normal"
    while index < length:
        ch = text[index]
        nxt = text[index + 1] if index + 1 < length else ""
        if state == "normal":
            if ch == "/" and nxt == "/":
                state = "line"
                out.append("  ")
                index += 2
                continue
            if ch == "/" and nxt == "*":
                state = "block"
                out.append("  ")
                index += 2
                continue
            if ch == '"':
                state = "string"
            elif ch == "'":
                state = "char"
            out.append(ch)
        elif state == "line":
            if ch == "\n":
                state = "normal"
                out.append(ch)
            else:
                out.append(" ")
        elif state == "block":
            if ch == "*" and nxt == "/":
                state = "normal"
                out.append("  ")
                index += 2
                continue
            out.append("\n" if ch == "\n" else " ")
        elif state == "string":
            out.append(ch)
            if ch == "\\" and index + 1 < length:
                out.append(text[index + 1])
                index += 2
                continue
            if ch == '"':
                state = "normal"
        elif state == "char":
            out.append(ch)
            if ch == "\\" and index + 1 < length:
                out.append(text[index + 1])
                index += 2
                continue
            if ch == "'":
                state = "normal"
        index += 1
    return "".join(out)


def _require(pattern: str, text: str, description: str, flags=re.S):
    if re.search(pattern, text, flags) is None:
        raise AssertionError(description)


def _extract_c_table(source: str, name: str) -> str:
    pattern = re.compile(
        r"static\s+const\s+struct\s+\w+\s+" + re.escape(name) + r"\s*\[\s*\]\s*="
    )
    match = pattern.search(source)
    if match is None:
        raise AssertionError(f"C selftest table definition missing: {name}")
    brace = source.find("{", match.end())
    if brace < 0:
        raise AssertionError(f"C selftest table initializer missing: {name}")
    return _scan_balanced(source, brace)


def _extract_function_body(source: str, signature: str) -> str:
    start = source.find(signature)
    if start < 0:
        raise AssertionError(f"C selftest function missing: {signature}")
    brace = source.find("{", start + len(signature))
    if brace < 0:
        raise AssertionError(f"C selftest function body missing: {signature}")
    return _scan_balanced(source, brace)


def _extract_c_for_block(body: str, header_pattern: str, label: str):
    match = re.search(header_pattern, body)
    if match is None:
        raise AssertionError(f"C selftest loop missing: {label}")
    header_start = match.start()
    brace = body.find("{", match.end())
    if brace < 0:
        raise AssertionError(f"C selftest loop body missing: {label}")
    block = _scan_balanced(body, brace)
    return header_start, brace, block


def check_c_runtime_execution(source: str):
    body = strip_c_comments(
        _extract_function_body(source, "static int test_vfs_hardening(struct vfs *vfs)")
    )
    path_start, _, path_loop = _extract_c_for_block(
        body,
        r"for\s*\(\s*path_index\s*=\s*0u\s*;",
        "VFS path edge-case runtime loop",
    )
    path_header = body[path_start:body.find("{", path_start)]
    _require(
        r"sizeof\s*\(\s*vfs_path_edge_cases\s*\)",
        path_header,
        "C path loop does not iterate over vfs_path_edge_cases",
    )
    _require(
        r"sizeof\s*\(\s*vfs_path_edge_cases\s*\[\s*0\s*\]\s*\)",
        path_header,
        "C path loop does not bound iterations by the path table element count",
    )
    _require(
        r"const\s+struct\s+vfs_path_edge_case\s*\*\s*edge\s*=\s*"
        r"&\s*vfs_path_edge_cases\s*\[\s*path_index\s*\]\s*;",
        path_loop,
        "C path runtime loop does not select each table row",
    )
    _require(
        r"normalize_result\s*=\s*vfs_normalize_path\s*\(\s*edge->path\s*,\s*out\s*\)\s*;",
        path_loop,
        "C path runtime loop does not capture vfs_normalize_path return code",
    )
    _require(
        r"normalize_len_result\s*=\s*"
        r"vfs_normalize_path_len\s*\(\s*edge->path\s*,\s*edge_length\s*,\s*out_len\s*\)\s*;",
        path_loop,
        "C path runtime loop does not capture vfs_normalize_path_len return code",
    )
    _require(
        r"if\s*\(\s*normalize_result\s*!=\s*expected_result\s*\|\|\s*"
        r"normalize_len_result\s*!=\s*expected_result\s*\)",
        path_loop,
        "C path runtime loop does not compare actual runtime return codes",
    )
    _require(
        r"if\s*\(\s*edge->accepted\s*!=\s*0\s*&&\s*"
        r"\(\s*vfs_streq\s*\(\s*out\s*,\s*edge->expected\s*\)\s*==\s*0\s*\|\|\s*"
        r"vfs_streq\s*\(\s*out_len\s*,\s*edge->expected\s*\)\s*==\s*0\s*\)\s*\)",
        path_loop,
        "C path runtime loop does not compare both normalized outputs against expected path",
    )
    if len(re.findall(r"return\s+fail\s*\(", path_loop)) < 3:
        raise AssertionError(
            "C path runtime loop does not fail on shape/decision/result mismatches"
        )
    _require(
        r"fnv1a32_byte\s*\(\s*path_hash\s*,\s*edge->accepted\s*!=\s*0\s*\?\s*1u\s*:\s*0u\s*\)",
        path_loop,
        "C path runtime loop does not hash accepted decision per row",
    )
    _require(
        r"fnv1a32_u32le\s*\(\s*path_hash\s*,\s*\(\s*uint32_t\s*\)\s*normalize_result\s*\)",
        path_loop,
        "C path runtime loop does not hash actual vfs_normalize_path return code",
    )
    _require(
        r"fnv1a32_u32le\s*\(\s*path_hash\s*,\s*\(\s*uint32_t\s*\)\s*normalize_len_result\s*\)",
        path_loop,
        "C path runtime loop does not hash actual vfs_normalize_path_len return code",
    )
    _require(
        r"actual_length\s*=\s*normalize_result\s*==\s*0\s*\?\s*"
        r"\(\s*uint32_t\s*\)\s*vfs_strlen\s*\(\s*out\s*\)\s*:\s*0u",
        path_loop,
        "C path runtime loop does not derive actual normalized output length",
    )
    _require(
        r"actual_len_length\s*=\s*normalize_len_result\s*==\s*0\s*\?\s*"
        r"\(\s*uint32_t\s*\)\s*vfs_strlen\s*\(\s*out_len\s*\)\s*:\s*0u",
        path_loop,
        "C path runtime loop does not derive actual normalized_len output length",
    )
    _require(
        r"fnv1a32_u32le\s*\(\s*path_hash\s*,\s*\(\s*uint32_t\s*\)\s*edge_length\s*\)",
        path_loop,
        "C path runtime loop does not hash raw row length",
    )
    _require(
        r"fnv1a32_bytes\s*\(\s*path_hash\s*,\s*edge->path\s*,\s*\(\s*uint32_t\s*\)\s*edge_length\s*\)",
        path_loop,
        "C path runtime loop does not hash raw row path",
    )
    _require(
        r"fnv1a32_bytes\s*\(\s*path_hash\s*,\s*out\s*,\s*actual_length\s*\)",
        path_loop,
        "C path runtime loop does not hash actual normalized output bytes",
    )
    _require(
        r"fnv1a32_bytes\s*\(\s*path_hash\s*,\s*out_len\s*,\s*actual_len_length\s*\)",
        path_loop,
        "C path runtime loop does not hash actual normalized_len output bytes",
    )
    _require(
        r"fnv1a32_bytes\s*\(\s*path_hash\s*,\s*edge->expected\s*,\s*expected_length\s*\)",
        path_loop,
        "C path runtime loop does not hash expected path per row",
    )
    _require(
        r"path_rows\s*\+\+\s*;",
        path_loop,
        "C path runtime loop does not count executed rows",
    )
    _require(
        r"path_rows\s*!=\s*\(\s*uint32_t\s*\)\s*\(\s*"
        r"sizeof\s*\(\s*vfs_path_edge_cases\s*\)\s*/\s*"
        r"sizeof\s*\(\s*vfs_path_edge_cases\s*\[\s*0\s*\]\s*\)\s*\)",
        body,
        "C path runtime loop does not verify executed row count",
    )

    bad_start, _, bad_loop = _extract_c_for_block(
        body,
        r"for\s*\(\s*bad_index\s*=\s*0u\s*;",
        "VFS UTF-8 corpus runtime loop",
    )
    bad_header = body[bad_start:body.find("{", bad_start)]
    _require(
        r"sizeof\s*\(\s*vfs_bad_utf8_cases\s*\)",
        bad_header,
        "C bad UTF-8 loop does not iterate over vfs_bad_utf8_cases",
    )
    _require(
        r"const\s+struct\s+vfs_bad_utf8_case\s*\*\s*bad\s*=\s*"
        r"&\s*vfs_bad_utf8_cases\s*\[\s*bad_index\s*\]\s*;",
        bad_loop,
        "C bad UTF-8 runtime loop does not select each table row",
    )
    _require(
        r"memcpy\s*\(\s*bad_path\s*\+\s*1u\s*,\s*bad->bytes\s*,\s*bad->length\s*\)",
        bad_loop,
        "C bad UTF-8 runtime loop does not build a path from each row",
    )
    for pattern, description in (
        (
            r"vfs_name_valid\s*\(\s*bad->bytes\s*\)\s*!=\s*0",
            "C bad UTF-8 runtime loop does not assert vfs_name_valid rejects the row",
        ),
        (
            r"vfs_node_create\s*\(\s*bad->bytes\s*,",
            "C bad UTF-8 runtime loop does not assert node creation rejects the row",
        ),
        (
            r"vfs_normalize_path_len\s*\(\s*bad_path\s*,\s*bad->length\s*\+\s*1u\s*,\s*out\s*\)\s*==\s*0",
            "C bad UTF-8 runtime loop does not assert normalization rejects the row",
        ),
        (
            r"vfs_normalize_path_len\s*\(\s*bad->bytes\s*,\s*bad->length\s*,\s*out\s*\)\s*==\s*0",
            "C bad UTF-8 runtime loop does not assert raw-byte normalization rejects the row",
        ),
        (
            r"fnv1a32_bytes\s*\(\s*bad_hash\s*,\s*bad->bytes\s*,\s*\(\s*uint32_t\s*\)\s*bad->length\s*\)",
            "C bad UTF-8 runtime loop does not hash each row payload",
        ),
        (
            r"bad_rows\s*\+\+\s*;",
            "C bad UTF-8 runtime loop does not count executed rows",
        ),
    ):
        _require(pattern, bad_loop, description)
    _require(
        r"bad_rows\s*!=\s*\(\s*uint32_t\s*\)\s*\(\s*"
        r"sizeof\s*\(\s*vfs_bad_utf8_cases\s*\)\s*/\s*"
        r"sizeof\s*\(\s*vfs_bad_utf8_cases\s*\[\s*0\s*\]\s*\)\s*\)",
        body,
        "C bad UTF-8 runtime loop does not verify executed row count",
    )
    if len(re.findall(r"return\s+fail\s*\(", bad_loop)) < 1:
        raise AssertionError(
            "C bad UTF-8 runtime loop does not fail on rejected-corpus violations"
        )

    marker_match = re.search(
        r'serial_puts\s*\(\s*"RBOS_L5_VFS_TABLE_EXEC_OK PATH_ROWS="\s*\)\s*;'
        r'\s*serial_put_u32\s*\(\s*path_rows\s*\)\s*;'
        r'\s*serial_puts\s*\(\s*" PATH_CHECKSUM="\s*\)\s*;'
        r'\s*serial_put_u32\s*\(\s*path_hash\s*\)\s*;'
        r'\s*serial_puts\s*\(\s*" BAD_ROWS="\s*\)\s*;'
        r'\s*serial_put_u32\s*\(\s*bad_rows\s*\)\s*;'
        r'\s*serial_puts\s*\(\s*" BAD_CHECKSUM="\s*\)\s*;'
        r'\s*serial_put_u32\s*\(\s*bad_hash\s*\)\s*;',
        body,
        re.S,
    )
    if marker_match is None:
        raise AssertionError(
            "C selftest table marker does not serialize runtime row counts and checksums"
        )
    if not (path_start < bad_start < marker_match.start()):
        raise AssertionError(
            "C selftest table marker must be emitted after both runtime table loops"
        )


def _strip_rb_comments(source: str) -> str:
    out = []
    for line in source.splitlines(keepends=True):
        in_string = False
        escaped = False
        cut = len(line)
        for index, ch in enumerate(line):
            if in_string:
                if escaped:
                    escaped = False
                elif ch == "\\":
                    escaped = True
                elif ch == '"':
                    in_string = False
            else:
                if ch == '"':
                    in_string = True
                elif ch == "#":
                    cut = index
                    break
        out.append(line[:cut] + ("\n" if line.endswith("\n") else ""))
    return "".join(out)


def _extract_rb_test(source: str, title: str) -> str:
    needle = 'test "' + title + '"'
    index = source.find(needle)
    if index < 0:
        raise AssertionError(f"simulator test missing: {title}")
    line_end = source.find("\n", index)
    if line_end < 0:
        raise AssertionError(f"simulator test body missing: {title}")
    end_match = re.search(r"(?m)^end\s*$", source[line_end + 1:])
    if end_match is None:
        raise AssertionError(f"simulator test end missing: {title}")
    return source[line_end + 1:line_end + 1 + end_match.start()]


def _extract_rb_indented_block(text: str, header_pattern: str, label: str) -> str:
    lines = text.splitlines()
    start = None
    indent = 0
    for index, line in enumerate(lines):
        if re.search(header_pattern, line):
            start = index
            indent = len(line) - len(line.lstrip(" "))
            break
    if start is None:
        raise AssertionError(f"simulator block missing: {label}")
    for index in range(start + 1, len(lines)):
        line = lines[index]
        if line.strip() == "end" and len(line) - len(line.lstrip(" ")) == indent:
            return "\n".join(lines[start:index + 1])
    raise AssertionError(f"simulator block terminator missing: {label}")


def _rb_string_bytes(literal: str) -> bytes:
    try:
        value = ast.literal_eval('"' + literal + '"')
    except Exception as exc:
        raise AssertionError(f"simulator string literal invalid: {literal!r}") from exc
    return value.encode("utf-8")


def check_simulator_coverage():
    sim_test = ROOT / "sim" / "tests" / "sim-tmpfs-vfs_test.rb"
    sim_source = _strip_rb_comments(sim_test.read_text(encoding="utf-8"))

    path_block = _extract_rb_test(
        sim_source, "tmpfs-vfs: path edge corpus matches independent host oracle"
    )
    rows = []
    for match in re.finditer(
        r'\{\s*raw:\s*"((?:[^"\\]|\\.)*)"\s*,\s*result:\s*"((?:[^"\\]|\\.)*)"\s*\}',
        path_block,
    ):
        rows.append((_rb_string_bytes(match.group(1)),
                     _rb_string_bytes(match.group(2))))
    if len(rows) < 12:
        raise AssertionError(f"too few simulator path oracle rows: {len(rows)}")
    seen = {raw for raw, _ in rows}
    for required_raw in (
        b"/a/../../b",
        b"..",
        b"/..",
        b"//..",
        b"/a/..",
        b"//a///b//",
    ):
        if required_raw not in seen:
            raise AssertionError(
                f"simulator path corpus missing required vector: {required_raw!r}"
            )
    for raw, expected in rows:
        got_ok, got_path = oracle_normalize(raw)
        expected_ok = expected != b""
        if got_ok != expected_ok or (got_ok and got_path != expected):
            raise AssertionError(
                "simulator path row disagrees with host oracle: "
                f"raw={raw!r} expected={expected!r} "
                f"oracle=({got_ok!r}, {got_path!r})"
            )
    path_loop = _extract_rb_indented_block(
        path_block, r"^\s*while\s+pi\s*<\s*length\s*\(\s*paths\s*\)", "sim path loop"
    )
    _require(
        r"set\s+c\s+to\s+paths\s*\[\s*pi\s*\]",
        path_loop,
        "simulator path loop does not select each table row",
    )
    _require(
        r"expect\s+SimVfs\.normalize_path\s*\(\s*c\.raw\s*\)\s+to\s+be\s+c\.result",
        path_loop,
        "simulator path loop does not assert normalize_path matches each row result",
    )
    _require(
        r'if\s+c\.result\s+is\s+""',
        path_loop,
        "simulator path loop lacks rejected-row operation branch",
    )
    _require(
        r'expect\s+SimVfs\.fs_write_file\s*\(\s*fs\s*,\s*c\.raw\s*,\s*"x"\s*,\s*420\s*\)'
        r'\.reason\s+to\s+be\s+"bad_path"',
        path_loop,
        "simulator path loop does not assert rejected rows fail fs_write_file",
    )
    _require(
        r'expect\s+SimVfs\.fs_lookup\s*\(\s*fs\s*,\s*c\.raw\s*\)\.reason\s+to\s+be\s+"bad_path"',
        path_loop,
        "simulator path loop does not assert rejected rows fail fs_lookup",
    )
    _require(
        r"set\s+pi\s+to\s+pi\s*\+\s*1",
        path_loop,
        "simulator path loop does not advance its row index",
    )

    malformed_block = _extract_rb_test(
        sim_source,
        "tmpfs-vfs: malformed UTF-8 paths are rejected by every validator and operation",
    )
    array_match = re.search(r"set\s+malformed\s+to\s+\[(.*?)\n\s*\]", malformed_block, re.S)
    if array_match is None:
        raise AssertionError("simulator malformed UTF-8 corpus array missing")
    malformed_rows = []
    for match in re.finditer(r"\[([0-9,\s]+)\]", array_match.group(1)):
        values = [int(part.strip()) for part in match.group(1).split(",")
                  if part.strip() != ""]
        if not values or any(value < 0 or value > 255 for value in values):
            raise AssertionError(
                f"simulator malformed UTF-8 row has invalid bytes: {values!r}"
            )
        malformed_rows.append(bytes(values))
    if len(malformed_rows) < 30:
        raise AssertionError(
            f"too few simulator malformed UTF-8 rows: {len(malformed_rows)}"
        )
    for raw in malformed_rows:
        if oracle_utf8_valid(raw):
            raise AssertionError(
                f"simulator malformed UTF-8 row accepted by oracle: {raw!r}"
            )
        if oracle_normalize(raw)[0]:
            raise AssertionError(
                f"simulator malformed path row accepted by oracle: {raw!r}"
            )
    malformed_loop = _extract_rb_indented_block(
        malformed_block,
        r"^\s*while\s+i\s*<\s*length\s*\(\s*malformed\s*\)",
        "sim malformed UTF-8 loop",
    )
    for pattern, description in (
        (
            r"set\s+raw\s+to\s+malformed\s*\[\s*i\s*\]",
            "simulator malformed loop does not select each row",
        ),
        (
            r"expect\s+SimVfs\.path_bytes_valid\s*\(\s*raw\s*\)\s+to\s+be\s+no",
            "simulator malformed loop does not assert path_bytes_valid rejects rows",
        ),
        (
            r"expect\s+SimVfs\.utf8_bytes_valid_any\s*\(\s*raw\s*\)\s+to\s+be\s+no",
            "simulator malformed loop does not assert utf8_bytes_valid_any rejects rows",
        ),
        (
            r'expect\s+SimVfs\.fs_write_file\s*\(\s*fs\s*,\s*raw\s*,\s*"x"\s*,\s*420\s*\)'
            r'\.reason\s+to\s+be\s+"bad_path"',
            "simulator malformed loop does not assert rejected rows fail fs_write_file",
        ),
        (
            r"set\s+i\s+to\s+i\s*\+\s*1",
            "simulator malformed loop does not advance its row index",
        ),
    ):
        _require(pattern, malformed_loop, description)


def check_runtime_mutation_detection(source: str):
    """Prove the oracle rejects decoupled/dead runtime marker mutations."""
    mutations = (
        (
            r"normalize_result = vfs_normalize_path\(edge->path, out\);",
            "normalize_result = edge->accepted != 0 ? 0 : -1;",
            "static path decision substituted for runtime normalize call",
        ),
        (
            r"\(uint32_t\)normalize_result",
            "(uint32_t)(edge->accepted != 0 ? 0 : -1)",
            "static expected code substituted for runtime return hash",
        ),
        (
            r"if\s*\(\s*normalize_result\s*!=\s*expected_result\s*\|\|\s*"
            r"normalize_len_result\s*!=\s*expected_result\s*\)",
            "if (0)",
            "runtime decision failure check removed",
        ),
        (
            r"fnv1a32_bytes\s*\(\s*path_hash\s*,\s*out\s*,\s*actual_length\s*\)",
            "fnv1a32_bytes(path_hash, edge->expected, actual_length)",
            "static expected bytes substituted for runtime output hash",
        ),
    )
    for pattern, replacement, description in mutations:
        mutated, count = re.subn(pattern, replacement, source, count=1)
        if count != 1:
            raise AssertionError(
                f"mutation self-test anchor missing: {pattern!r} ({description})"
            )
        try:
            check_c_runtime_execution(mutated)
        except AssertionError:
            continue
        raise AssertionError(
            f"runtime marker mutation was not rejected: {description}"
        )
    # Mutating the parsed table must change the host marker, proving the
    # expected checksum is bound to row data and not a constant.
    base = table_marker(source)
    row_pattern = (
        r'(VFS_PATH_CASE\(\s*"/a/b/\.\."\s*,\s*"/a"\s*,\s*)1(\s*\))'
    )
    mutated_source, count = re.subn(row_pattern, r"\g<1>0\2", source, count=1)
    if count != 1:
        raise AssertionError("marker mutation self-test failed to alter table row")
    if table_marker(mutated_source) == base:
        raise AssertionError("host marker did not change after table mutation")


def check_c_tables():
    source = SELFTEST.read_text(encoding="utf-8")
    path_table = _extract_c_table(source, "vfs_path_edge_cases")
    bad_table = _extract_c_table(source, "vfs_bad_utf8_cases")
    paths = parse_path_table(path_table)
    if len(paths) < 12:
        raise AssertionError(f"too few VFS path oracle table rows: {len(paths)}")
    seen = {raw for raw, _, _ in paths}
    required = {
        b"/a/../../b",
        b"..",
        b"/..",
        b"//..",
        b"/a/..",
        b"//a///b//",
    }
    missing = required - seen
    if missing:
        raise AssertionError(f"VFS path table missing required vectors: {missing!r}")
    for raw, expected, accepted in paths:
        got_ok, got_path = oracle_normalize(raw)
        if got_ok != accepted or got_path != expected:
            raise AssertionError(
                "C VFS path table row disagrees with host oracle: "
                f"raw={raw!r} expected=({accepted!r}, {expected!r}) "
                f"oracle=({got_ok!r}, {got_path!r})"
            )

    bad_cases = parse_bad_utf8_table(bad_table)
    if len(bad_cases) < 30:
        raise AssertionError(f"too few bad UTF-8 corpus rows: {len(bad_cases)}")
    seen_bad = set(bad_cases)
    for required_bad in (
        b"\xc0\xaf",
        b"\xe0\x80\xaf",
        b"\xf0\x80\x80\xaf",
        b"\xed\xa0\x80",
        b"\xf4\x90\x80\x80",
        b"\x80",
        b"\xc2",
        b"\xe0\xa0",
        b"\xf0\x90\x80",
    ):
        if required_bad not in seen_bad:
            raise AssertionError(
                f"C UTF-8 corpus missing required vector: {required_bad!r}"
            )
    for raw in bad_cases:
        if oracle_utf8_valid(raw):
            raise AssertionError(
                f"C UTF-8 corpus row is valid under strict host oracle: {raw!r}"
            )

    check_c_runtime_execution(source)
    check_runtime_mutation_detection(source)
    check_simulator_coverage()


def check_unicode_policy_table():
    """Audit generated C ranges against the independent host range oracle."""
    text = UNICODE_POLICY.read_text(encoding="utf-8")
    rows = re.findall(r"\{\s*0x([0-9A-Fa-f]+)u\s*,\s*0x([0-9A-Fa-f]+)u\s*\}",
                      text)
    c_ranges = tuple((int(first, 16), int(last, 16))
                     for first, last in rows)
    if not c_ranges:
        raise AssertionError("generated C Unicode policy table has no ranges")
    oracle_ranges = oracle_reject_ranges()
    if c_ranges != oracle_ranges:
        for index, (left, right) in enumerate(zip(c_ranges, oracle_ranges)):
            if left != right:
                raise AssertionError(
                    "C Unicode policy table diverges from independent oracle "
                    f"at {index}: C={left!r} oracle={right!r}"
                )
        raise AssertionError(
            "C Unicode policy table range count diverges from oracle: "
            f"C={len(c_ranges)} oracle={len(oracle_ranges)}"
        )


def check_tmpfs_stack_key_wipe():
    """Audit SipHash/constant-time/wipe source and state-teardown key wipe."""
    tmpfs = (ROOT / "fs" / "tmpfs.c").read_text(encoding="utf-8")
    siphash_sig = "static void tmpfs_siphash24("
    sig_start = tmpfs.find(siphash_sig)
    if sig_start < 0:
        raise AssertionError("C selftest function missing: " + siphash_sig)
    if "__attribute__((noinline))" not in tmpfs[max(0, sig_start - 80):sig_start]:
        raise AssertionError("tmpfs_siphash24 is not marked noinline")
    body = strip_c_comments(_extract_function_body(tmpfs, siphash_sig))
    sig_text = tmpfs[sig_start:tmpfs.find("{", sig_start)]
    _require(
        r"uint64_t\s*\*\s*out",
        sig_text,
        "tmpfs_siphash24 does not write through an out-parameter",
    )
    _require(
        r"\*\s*out\s*=",
        body,
        "tmpfs_siphash24 does not write its result directly through out",
    )
    if re.search(r"\buint64_t\s+result\b", body):
        raise AssertionError(
            "tmpfs_siphash24 retains a named result local that could spill"
        )
    # The only permitted early return is the null out-pointer guard before
    # key material is loaded.  All key-derived work must be wiped afterwards.
    guard = re.search(
        r"if\s*\(\s*out\s*==\s*0\s*\)\s*\{\s*return\s*;\s*\}",
        body,
    )
    if guard is None:
        raise AssertionError("tmpfs_siphash24 missing null out-parameter guard")
    after_guard = body[guard.end():]
    wipe_offset = after_guard.find("tmpfs_secret_wipe")
    if wipe_offset < 0:
        raise AssertionError("tmpfs_siphash24 never wipes key-derived state")
    if re.search(r"\breturn\b", after_guard[:wipe_offset]):
        raise AssertionError(
            "tmpfs_siphash24 returns before wiping key-derived stack state"
        )
    for target in ("work.word", "work", "key_low", "key_high"):
        _require(
            r"tmpfs_secret_wipe\s*\(\s*&\s*" + re.escape(target)
            + r"\s*,\s*sizeof\s*\(\s*" + re.escape(target)
            + r"\s*\)\s*\)",
            body,
            f"tmpfs_siphash24 does not wipe key-derived state {target}",
        )
    wipe_sig = "static void tmpfs_secret_wipe("
    wipe_start = tmpfs.find(wipe_sig)
    if wipe_start < 0:
        raise AssertionError("C selftest function missing: " + wipe_sig)
    if "__attribute__((noinline))" not in tmpfs[max(0, wipe_start - 80):wipe_start]:
        raise AssertionError("tmpfs_secret_wipe is not marked noinline")
    wipe_body = strip_c_comments(_extract_function_body(tmpfs, wipe_sig))
    _require(
        r"volatile\s+uint8_t\s*\*\s*bytes",
        wipe_body,
        "tmpfs_secret_wipe does not use an optimization-resistant volatile wipe",
    )
    if len(re.findall(r"__asm__\s+volatile", wipe_body)) < 2:
        raise AssertionError(
            "tmpfs_secret_wipe lacks leading/trailing compiler barriers"
        )
    ct_sig = "static int tmpfs_constant_time_equal_u128("
    ct_start = tmpfs.find(ct_sig)
    if ct_start < 0:
        raise AssertionError("C selftest function missing: " + ct_sig)
    if "__attribute__((noinline))" not in tmpfs[max(0, ct_start - 80):ct_start]:
        raise AssertionError(
            "tmpfs_constant_time_equal_u128 is not marked noinline"
        )
    ct_body = strip_c_comments(_extract_function_body(tmpfs, ct_sig))
    _require(
        r"equal_mask\s*=\s*nonzero\s*\^\s*1u",
        ct_body,
        "tmpfs_constant_time_equal_u128 does not derive a mask-based result",
    )
    _require(
        r"return\s*\(\s*int\s*\)\s*\(\s*equal_mask\s*&\s*1u\s*\)",
        ct_body,
        "tmpfs_constant_time_equal_u128 does not mask-return equality",
    )
    if re.search(r"difference\s*==\s*0u", ct_body):
        raise AssertionError(
            "tmpfs_constant_time_equal_u128 uses an ordinary equality branch"
        )
    if len(re.findall(r"__asm__\s+volatile", ct_body)) < 2:
        raise AssertionError(
            "tmpfs_constant_time_equal_u128 lacks compiler barriers"
        )
    tag_body = strip_c_comments(
        _extract_function_body(tmpfs, "static void tmpfs_node_registry_tag(")
    )
    _require(
        r"tmpfs_secret_wipe\s*\(\s*message\s*,\s*sizeof\s*\(\s*message\s*\)\s*\)",
        tag_body,
        "tmpfs_node_registry_tag does not wipe the MAC message buffer",
    )
    teardown = strip_c_comments(
        _extract_function_body(
            tmpfs, "static void tmpfs_state_scrub_and_free("
        )
    )
    _require(
        r"tmpfs_secret_wipe\s*\(\s*state\s*,\s*sizeof\s*\(\s*\*\s*state\s*\)\s*\)",
        teardown,
        "tmpfs state teardown does not zeroize the key-bearing state",
    )


def check_vfs_scrub_wipe():
    """Audit VFS compiler-resistant scrub-free and backing-buffer zeroization."""
    vfs = (ROOT / "fs" / "vfs.c").read_text(encoding="utf-8")
    vfs_code = strip_c_comments(vfs)
    wipe_sig = "static void vfs_secret_wipe("
    wipe_start = vfs.find(wipe_sig)
    if wipe_start < 0:
        raise AssertionError("C VFS function missing: " + wipe_sig)
    if "__attribute__((noinline))" not in vfs[max(0, wipe_start - 80):wipe_start]:
        raise AssertionError("vfs_secret_wipe is not marked noinline")
    wipe_body = strip_c_comments(_extract_function_body(vfs, wipe_sig))
    _require(
        r"volatile\s+uint8_t\s*\*\s*bytes",
        wipe_body,
        "vfs_secret_wipe does not use an optimization-resistant volatile wipe",
    )
    _require(
        r"\*\s*bytes\+\+\s*=\s*0u\s*;",
        wipe_body,
        "vfs_secret_wipe does not store zero through the volatile pointer",
    )
    if len(re.findall(r"__asm__\s+volatile", wipe_body)) < 2:
        raise AssertionError(
            "vfs_secret_wipe lacks leading/trailing compiler barriers"
        )
    scrub_sig = "static void vfs_scrub_free("
    scrub_body = strip_c_comments(_extract_function_body(vfs, scrub_sig))
    _require(
        r"vfs_secret_wipe\s*\(\s*buffer\s*,\s*length\s*\)",
        scrub_body,
        "vfs_scrub_free does not invoke the compiler-resistant wipe",
    )
    _require(
        r"kfree\s*\(\s*buffer\s*\)",
        scrub_body,
        "vfs_scrub_free does not free the wiped buffer",
    )
    finalize_body = strip_c_comments(
        _extract_function_body(vfs, "static void vfs_node_finalize_locked(")
    )
    _require(
        r"vfs_scrub_free\s*\(\s*node->data\s*,\s*node->capacity\s*\)",
        finalize_body,
        "VFS node teardown does not scrub node backing storage before free",
    )
    # Nothing outside the scrub helper may free a buffer raw; only the node
    # structure itself is freed directly after its backing store is scrubbed.
    for match in re.finditer(r"\bkfree\s*\(\s*([^)]*)\)", vfs_code):
        arg = match.group(1).strip()
        if arg not in ("buffer", "node"):
            raise AssertionError(
                f"fs/vfs.c frees a buffer without vfs_scrub_free: {match.group(0)}"
            )
    if len(re.findall(r"\bvfs_scrub_free\s*\(", vfs_code)) < 20:
        raise AssertionError(
            "fs/vfs.c does not scrub transaction and backing buffers on all paths"
        )


def check_tmpfs_disassembly(obj_path: str):
    """Verify the optimized object retains constant-time/wipe properties."""
    import subprocess

    output = subprocess.check_output(
        ["objdump", "-d", "--no-show-raw-insn", obj_path], text=True
    )
    functions = {}
    current = None
    for line in output.splitlines():
        match = re.match(r"^[0-9a-f]+ <([^>]+)>:$", line)
        if match:
            current = match.group(1)
            functions[current] = []
        elif current is not None and line.startswith(" "):
            functions[current].append(line.strip())
    for name in (
        "tmpfs_secret_wipe",
        "tmpfs_siphash24",
        "tmpfs_constant_time_equal_u128",
    ):
        if name not in functions or not functions[name]:
            raise AssertionError(
                f"optimized object missing hardened symbol {name}"
            )
    wipe = "\n".join(functions["tmpfs_secret_wipe"])
    if not re.search(r"movb\s+\$0x0,", wipe):
        raise AssertionError(
            "tmpfs_secret_wipe disassembly does not emit volatile zero stores"
        )
    ct = "\n".join(functions["tmpfs_constant_time_equal_u128"])
    if re.search(r"\bj[a-z]+\s", ct):
        raise AssertionError(
            "tmpfs_constant_time_equal_u128 disassembly contains conditional branches"
        )
    for required in ("neg", "or", "shr", "xor"):
        if not re.search(r"\b" + required + r"\b", ct):
            raise AssertionError(
                "tmpfs_constant_time_equal_u128 disassembly missing mask op "
                + required
            )
    siphash = "\n".join(functions["tmpfs_siphash24"])
    wipe_calls = len(re.findall(r"call.*<tmpfs_secret_wipe>", siphash))
    if wipe_calls < 3:
        raise AssertionError(
            "tmpfs_siphash24 disassembly does not call tmpfs_secret_wipe for "
            "work/key state"
        )
    # Result must be written through the out-pointer rather than returned.
    if re.search(r"mov\s+%rcx,\(%rbx\)", siphash) is None:
        # Accept a different callee-saved register only if the out pointer is
        # loaded from the fifth argument and written; require a memory store.
        if re.search(r"mov\s+%r[a-z0-9]+,\(%r[a-z0-9]+\)", siphash) is None:
            raise AssertionError(
                "tmpfs_siphash24 disassembly does not store through out pointer"
            )


def main():
    if "--check-disassembly" in sys.argv:
        idx = sys.argv.index("--check-disassembly")
        if idx + 1 >= len(sys.argv):
            raise AssertionError("--check-disassembly requires an object path")
        check_tmpfs_disassembly(sys.argv[idx + 1])
        print("[PASS] tmpfs crypto disassembly retains constant-time/wipe guarantees")
        return 0
    check_explicit_vectors()
    check_unicode_policy_table()
    check_c_tables()
    check_tmpfs_stack_key_wipe()
    check_vfs_scrub_wipe()
    source = SELFTEST.read_text(encoding="utf-8")
    if "--print-table-marker" in sys.argv:
        print(table_marker(source))
        return 0
    print("[PASS] VFS path/UTF-8 independent host oracle agrees with C and simulator corpora")


if __name__ == "__main__":
    sys.exit(main())
