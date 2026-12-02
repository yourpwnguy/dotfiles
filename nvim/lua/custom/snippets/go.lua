local ls = require "luasnip"
local s = ls.snippet
local t = ls.text_node
local i = ls.insert_node

return {
  s("goerr", {
    t "if err != nil {",
    t { "", "\treturn err" },
    t { "", "}" },
    i(0),
  }),
  s("goret", {
    t "if err != nil {",
    t { "", "\treturn" },
    t { "", "}" },
    i(0),
  }),
  s("pr", { t 'fmt.Println("', i(1), t '")' }),
  s("fr", {
    t "fmt.Fprintln(os.Stderr, ",
    i(1),
    t ")",
  }),
}
