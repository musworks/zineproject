-- filters/mus-divider.lua
-- Transforms Markdown '---' into \musdivider for LaTeX/XeLaTeX,
-- while preserving default horizontal rule for DOCX/Word.

function HorizontalRule()
  if FORMAT:match 'latex' then
    return pandoc.RawBlock('latex', '\\musdivider')
  elseif FORMAT:match 'docx' then
    return nil -- Keep native horizontal rule in Word
  end
end
