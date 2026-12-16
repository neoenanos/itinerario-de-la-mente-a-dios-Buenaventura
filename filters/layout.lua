-- Layout marks that the other filters do not cover:
--   ::: page-break / right / justify / code / toc / numeros
--   []{.tab} []{.tab-N} []{.dotfill} [text]{color="#rrggbb" bg="#rrggbb"}
--   ![](img){.wrap-left|.wrap-right x= lines= raise=}   ![](img){.bleed y=}   ![](img){raise= drop=}
local latex = FORMAT:match("latex") ~= nil
local ENV = { right = "rightalign", justify = "justified", code = "code", toc = "toc", numeros = "numeros" }

local function raw(s) return pandoc.RawInline("latex", s) end
local function rawblock(s) return pandoc.RawBlock("latex", s) end

local function style(el, css)
  el.attributes.style = (el.attributes.style or "") .. css
  return el
end

local function hardbreaks(blocks)
  return blocks:walk({ SoftBreak = function() return pandoc.LineBreak() end })
end

function Div(el)
  if el.classes:includes("page-break") then
    if latex then return rawblock("\\clearpage") end
    return style(el, "break-before: page; page-break-before: always;")
  end
  for _, class in ipairs(el.classes) do
    if class == "center" or class == "verse" then
      -- the environment comes from center.lua / verse-sections.lua
      el.content = hardbreaks(el.content)
      return el
    elseif ENV[class] then
      local body = hardbreaks(el.content)
      if not latex then
        el.content = body
        el.attributes["raise"] = nil
        if class == "right" then return style(el, "text-align: right;") end
        return el
      end
      local open = "\\begin{" .. ENV[class] .. "}"
      if el.attributes.raise then open = "\\vspace*{-" .. el.attributes.raise .. "}" .. open end
      body:insert(1, rawblock(open))
      body:insert(rawblock("\\end{" .. ENV[class] .. "}"))
      return body
    end
  end
end

function HorizontalRule()
  if latex then return rawblock("\\fullrule") end
end

function Span(el)
  local n = el.classes:includes("tab") and 1
  for _, class in ipairs(el.classes) do n = n or tonumber(class:match("^tab%-(%d+)$")) end
  if n then
    if latex then return raw(("\\tab{}"):rep(n)) end
    return style(el, ("display: inline-block; width: %.2fcm;"):format(1.251 * n))
  end
  if el.classes:includes("dotfill") then
    return latex and raw("\\dotleader{}") or pandoc.Str(" … ")
  end
  local color, bg = el.attributes.color, el.attributes.bg
  if color or bg then
    el.attributes.color, el.attributes.bg = nil, nil
    if latex then
      local out = el.content
      if color then
        out:insert(1, raw("\\textcolor[HTML]{" .. color:sub(2):upper() .. "}{"))
        out:insert(raw("}"))
      end
      if bg then
        out:insert(1, raw("{\\fboxsep=0pt\\colorbox[HTML]{" .. bg:sub(2):upper() .. "}{"))
        out:insert(raw("}}"))
      end
      return out
    end
    return style(el, (color and "color: " .. color .. ";" or "") .. (bg and "background: " .. bg .. ";" or ""))
  end
end

function Image(el)
  local a = el.attributes
  local side = el.classes:includes("wrap-right") and "right" or el.classes:includes("wrap-left") and "left"
  local bleed = el.classes:includes("bleed")
  local size = "width=" .. (a.width or "\\linewidth") .. (a.height and ",height=" .. a.height or "")
  if not side and not bleed then
    -- raise: how far the picture moves up into the space above it (negative: down)
    -- drop: how far it then hangs into the space below
    local up, drop = a.raise, a.drop or "0pt"
    a.raise, a.drop = nil, nil
    if latex and up then
      return raw(("\\raisebox{-%s}[\\dimexpr\\height-%s\\relax][0pt]{\\includegraphics[%s]{%s}}"):format(drop, up, size, el.src))
    end
    return el
  end
  if not latex then
    a.x, a.y, a.lines, a.raise, a.height = nil, nil, nil, nil, nil
    if side then return style(el, "float: " .. side .. ";") end
    return el
  end
  local pic = ("\\includegraphics[%s]{%s}"):format(size, el.src)
  if side then
    -- x is the left edge of the picture; the text is narrowed up to it (or past it).
    -- Inside a paragraph the mark goes at a line end: the paragraph is resumed below it.
    local w = side == "right" and "\\dimexpr\\textwidth-" .. a.x or "\\dimexpr" .. a.x .. "+" .. a.width
    local up = a.raise and "\\vspace*{-" .. a.raise .. "}" or ""
    return raw(("\\global\\wrapwidth=\\dimexpr\\textwidth-(%s)\\relax\\ifhmode\\unskip\\par\\vskip-\\parskip\\fi\\begin{wrapfigure}[%s]{%s}{%s\\relax}%s%s%s\\end{wrapfigure}\\noindent\\ignorespaces ")
      :format(w, a.lines, side:sub(1, 1), w, up, side == "left" and "\\hspace*{" .. a.x .. "}" or "", pic))
  end
  if a.y then
    -- full-page picture that starts y below the top of the text block (negative: above it)
    return raw(("\\smash{\\raisebox{\\dimexpr 9.35bp-%s-\\height}{\\rlap{%s}}}"):format(a.y, pic))
  end
  return raw(("\\makebox[\\linewidth][c]{\\raisebox{0pt}[\\dimexpr\\height-%s\\relax]{%s}}"):format(a.raise or "0pt", pic))
end
