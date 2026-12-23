#
#
#           Leng function summaries
#        (c) Copyright 2026 Andreas Rumpf
#
#    See the file "license.txt", included in this
#    distribution, for details about the copyright.
#

## The nifcore reader for the `(smry …)` pragma `hexer/funcsummary` writes on every
## proc (wire format: `doc/tags.md`) and the questions its readers ask. Shared by the
## shoggoth optimizer and arkham.

import std / assertions
import nifcore, nifcdecl

type
  ParamEffect* = object
    cls*: uint32
    reads*, writes*, slotWritten*, escapes*: bool
    constRef*: bool                  ## `(constref)`: the parameter is a pointer
                                     ## `lengcgen` introduced for a by-value
                                     ## source parameter. Nothing can write
                                     ## through it — the precondition that
                                     ## licensed the pointer, not an analysis
                                     ## result, so it outlives `callsUnknown`.

  FunctionSummary* = object
    writesGlobal*, readsGlobal*, callsUnknown*, raises*: bool
    emit*: bool                      ## an `emit` naming a location: the body is
                                     ## left as written (see hexer/funcsummary)
    noReturn*: bool                  ## `(attr "noreturn")` — control never comes
                                     ## back, so nothing after the call observes
                                     ## anything it wrote. Not part of `(smry …)`;
                                     ## read off the same pragmas node.
    resultCls*: uint32
    resultEscapes*: bool
    params*: seq[ParamEffect]

func paramMayWrite*(s: FunctionSummary; idx: int): bool {.inline.} =
  ## `constRef` survives `callsUnknown`: that blanket is there because an
  ## unseen callee might write through a pointer it was handed, but a by-value
  ## source parameter can only be passed onwards by value (again `(constref)`)
  ## or copied; a location in it that a `var T`/`lent T` result hands back is
  ## written by the caller, through the result, not by this call. It says
  ## nothing about the pointee — another argument may alias
  ## the same object and be written through, which is why callers ask about
  ## every argument position separately. See `hexer/funcsummary`.
  if idx < 0 or idx >= s.params.len: return true
  if s.params[idx].constRef: return false
  if s.callsUnknown: return true
  result = s.params[idx].writes or s.params[idx].slotWritten

func paramEscapes*(s: FunctionSummary; idx: int): bool {.inline.} =
  ## Whether the callee lets pointers into this param's graph out. Conservative
  ## on out-of-range actuals (varargs) and unknown callees.
  if s.callsUnknown: return true
  if idx < 0 or idx >= s.params.len: return true
  result = s.params[idx].escapes

# ---- the reader -------------------------------------------------------------
# `hexer/funcsummary` reads the same format on the older nifcursors API. Note: never
# `return` out of an `into`/`loopInto` body — that skips cursor restoration.

proc readParamSummary(n: var Cursor; s: var FunctionSummary) =
  n.into:
    if n.hasMore and n.kind == IntLit:
      let idx = int(intVal(n))
      inc n
      if idx >= 0:
        while s.params.len <= idx: s.params.add ParamEffect()
        var cls = uint32(idx)
        if n.hasMore and n.kind == IntLit:
          cls = uint32(intVal(n))
          inc n
        s.params[idx].cls = cls
        while n.hasMore:
          if n.kind == Ident:
            case strVal(n)
            of "reads": s.params[idx].reads = true
            of "writes": s.params[idx].writes = true
            of "slot": s.params[idx].slotWritten = true
            of "escapes": s.params[idx].escapes = true
            of "constref": s.params[idx].constRef = true
            else: discard
            inc n
          else:
            skip n
    while n.hasMore: skip n         # drain so `into` sees rem == 0

proc readSummary(n: var Cursor; outSummary: var FunctionSummary) =
  outSummary = FunctionSummary()
  var sawResult = false
  n.into:
    while n.hasMore:
      if n.kind == Ident:
        case strVal(n)
        of "writeGlobal": outSummary.writesGlobal = true; inc n
        of "readGlobal": outSummary.readsGlobal = true; inc n
        of "callsUnknown": outSummary.callsUnknown = true; inc n
        of "raises": outSummary.raises = true; inc n
        of "emit": outSummary.emit = true; inc n
        of "resultEscapes": outSummary.resultEscapes = true; inc n
        of "result":
          inc n
          if n.hasMore and n.kind == IntLit:
            outSummary.resultCls = uint32(intVal(n))
            sawResult = true
            inc n
        else: inc n
      elif n.kind == TagLit and n.substructureKind == ParamU:
        readParamSummary(n, outSummary)
      else:
        skip n
  if not sawResult:
    outSummary.resultCls = uint32(outSummary.params.len)

proc readSummaryPragma*(pragmas: Cursor; outSummary: var FunctionSummary): bool =
  ## Reads a proc's `(smry …)` and its `(attr "noreturn")`, which is a separate
  ## pragma but the same question: what can this callee do to memory we cached?
  ## True when either was present — a bare `noreturn` proc still deserves a table
  ## entry, since it is the one callee that provably clobbers nothing.
  if pragmas.kind != TagLit: return false
  var found = false
  var noRet = false
  var p = pragmas
  p.loopInto:
    if p.kind == TagLit and p.pragmaKind == SmryP:
      if not found:
        var q = p
        readSummary(q, outSummary)
        found = true
    elif p.kind == TagLit and p.pragmaKind == AttrP:
      var q = p
      q.into:
        while q.hasMore:
          if q.kind == StrLit and strVal(q) == "noreturn": noRet = true
          skip q
    skip p
  if noRet:
    outSummary.noReturn = true
    found = true
  result = found
