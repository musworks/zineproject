-- filters/zine-layouts.lua
-- Supports Musworks B6 editorial layout modes in Markdown:
--   - Fenced divs: ::: prose, ::: dialogue, ::: fragment, ::: opener, ::: gap
--   - Document-level YAML metadata: layout: prose | dialogue | fragment | opener
--   - Intentional line break preservation inside dialogue/fragment modes
--   - Clean fallback for DOCX editorial review

local stringify = pandoc.utils.stringify

local doc_layout = nil
local preserve_breaks_global = false

-- Convert SoftBreak -> LineBreak inside blocks when preserving intentional breaks
local function preserve_soft_breaks(blocks)
  local walker = {
    SoftBreak = function(_)
      return pandoc.LineBreak()
    end
  }
  local out = {}
  for _, blk in ipairs(blocks) do
    table.insert(out, pandoc.walk_block(blk, walker))
  end
  return out
end

-- Escape basic LaTeX special characters in metadata/attribute strings
local function tex_escape(s)
  if not s or s == "" then return "" end
  s = s:gsub("\\", "\\textbackslash{}")
  s = s:gsub("([&%%$#_{}])", "\\%1")
  s = s:gsub("~", "\\textasciitilde{}")
  s = s:gsub("%^", "\\textasciicircum{}")
  return s
end

local function has_class(el, name)
  for _, c in ipairs(el.classes) do
    if c == name then return true end
  end
  return false
end

function Meta(meta)
  if meta.layout then
    doc_layout = string.lower(stringify(meta.layout))
  end
  if meta["preserve-breaks"] ~= nil then
    preserve_breaks_global = (meta["preserve-breaks"] == true)
  end

  if FORMAT:match("latex") and doc_layout then
    if doc_layout == "prose" then
      meta["doc-layout-env"] = pandoc.MetaString("zineprose")
    elseif doc_layout == "dialogue" then
      meta["doc-layout-env"] = pandoc.MetaString("zinedialogue")
      preserve_breaks_global = true
    elseif doc_layout == "fragment" then
      meta["doc-layout-env"] = pandoc.MetaString("zinefragment")
      preserve_breaks_global = true
    elseif doc_layout == "opener" then
      meta["chapter-opener"] = pandoc.MetaBool(true)
    end
  elseif doc_layout == "dialogue" or doc_layout == "fragment" then
    preserve_breaks_global = true
  end

  return meta
end

function Div(el)
  -- 1. Standard Prose
  if has_class(el, "prose") then
    if FORMAT:match("latex") then
      local out = { pandoc.RawBlock("latex", "\\begin{zineprose}") }
      for _, b in ipairs(el.content) do table.insert(out, b) end
      table.insert(out, pandoc.RawBlock("latex", "\\end{zineprose}"))
      return out
    end
    return el.content
  end

  -- 2. Experimental Dialogue
  if has_class(el, "dialogue") then
    local content = preserve_soft_breaks(el.content)
    if FORMAT:match("latex") then
      local gap = el.attributes["gap"]
      local begin_cmd = gap and ("\\begin{zinedialogue}[" .. gap .. "]") or "\\begin{zinedialogue}"
      local out = { pandoc.RawBlock("latex", begin_cmd) }
      for _, b in ipairs(content) do table.insert(out, b) end
      table.insert(out, pandoc.RawBlock("latex", "\\end{zinedialogue}"))
      return out
    end
    return content
  end

  -- 3. Fragment Layout
  if has_class(el, "fragment") then
    local content = preserve_soft_breaks(el.content)
    if FORMAT:match("latex") then
      local vspace = el.attributes["vspace"]
      local pos = el.attributes["position"]
      local begin_cmd = vspace and ("\\begin{zinefragment}[" .. vspace .. "]") or "\\begin{zinefragment}"
      local out = { pandoc.RawBlock("latex", begin_cmd) }
      if pos == "center" or pos == "bottom" then
        table.insert(out, pandoc.RawBlock("latex", "\\vspace*{\\fill}"))
      end
      for _, b in ipairs(content) do table.insert(out, b) end
      if pos == "center" then
        table.insert(out, pandoc.RawBlock("latex", "\\vspace*{\\fill}"))
      end
      table.insert(out, pandoc.RawBlock("latex", "\\end{zinefragment}"))
      return out
    end
    return content
  end

  -- 4. Chapter Opener
  if has_class(el, "opener") then
    local label = el.attributes["label"] or ""
    local title = el.attributes["title"] or ""
    local subtitle = el.attributes["subtitle"] or ""
    local intro = el.attributes["intro"] or ""
    local offset = el.attributes["offset"] or ""
    local pagebreak = el.attributes["pagebreak"] or ""

    -- Allow first Header inside ::: opener to supply the title if attribute omitted
    local body_blocks = {}
    for _, b in ipairs(el.content) do
      if b.t == "Header" and title == "" then
        title = stringify(b)
      else
        table.insert(body_blocks, b)
      end
    end

    if FORMAT:match("latex") then
      local cmd = string.format(
        "\\zinechapteropener{%s}{%s}{%s}{%s}{%s}",
        tex_escape(label),
        tex_escape(title),
        tex_escape(subtitle),
        tex_escape(intro),
        offset
      )
      local out = { pandoc.RawBlock("latex", cmd) }
      for _, b in ipairs(body_blocks) do table.insert(out, b) end
      if pagebreak == "true" or pagebreak == "after" then
        table.insert(out, pandoc.RawBlock("latex", "\\clearpage"))
      end
      return out
    else
      -- Clean DOCX fallback
      local out = {}
      if label ~= "" then
        table.insert(out, pandoc.Para({ pandoc.Emph({ pandoc.Str(label) }) }))
      end
      if title ~= "" then
        table.insert(out, pandoc.Header(1, { pandoc.Str(title) }))
      end
      if subtitle ~= "" then
        table.insert(out, pandoc.Para({ pandoc.Emph({ pandoc.Str(subtitle) }) }))
      end
      if intro ~= "" then
        table.insert(out, pandoc.Para({ pandoc.Str(intro) }))
      end
      for _, b in ipairs(body_blocks) do table.insert(out, b) end
      return out
    end
  end

  -- 5. Vertical Gap / Spacer
  if has_class(el, "gap") or has_class(el, "spacer") then
    if FORMAT:match("latex") then
      local h = el.attributes["height"] or el.attributes["size"] or "1.5\\baselineskip"
      return pandoc.RawBlock("latex", "\\zinegap[" .. h .. "]")
    else
      return pandoc.Para({})
    end
  end

  return el
end

function Pandoc(doc)
  if preserve_breaks_global then
    doc.blocks = preserve_soft_breaks(doc.blocks)
  end
  return doc
end
