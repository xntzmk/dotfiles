-- LocaleSail 默认配置：项目约定直接写在这里，setup(opts) 可就地覆盖
local M = {
  -- 参与预览/悬停/跳转的文件类型
  filetypes = { "vue", "javascript", "typescript", "javascriptreact", "typescriptreact" },

  -- 语言包根目录（相对项目根；项目根 = 向上找到的 package.json 目录）
  locales_dir = "src/i18n/lang",

  -- 源码路径推导基准：key 前缀 = 源文件相对此目录的路径
  source_base = "src",

  -- 预览语言（gd 也跳转到该语言）
  preview_locale = "zh-cn",

  -- 默认识别的翻译函数（无 scope：key 需是完整点分路径，或靠源文件路径推导）
  callers = { "this.$t", "i18n.t", "$t", "t" },

  -- scope 工厂：const t = useLocale('scope') 之后 t('hash') 解析为 scope.hash
  scoped_factories = { "useLocale" },

  -- 模块级翻译函数（import 引入，文件内无声明）
  extra_scopes = { globalT = "globalVar" },

  preview = true,
  hover = true,
  -- 鼠标悬停在 key 上自动弹浮窗（替代光标静止触发）
  mouse_hover = true,
  mouse_hover_delay = 200,
  definition = true,

  debounce = 120,
}

function M.setup(opts)
  for key, value in pairs(opts or {}) do
    M[key] = value
  end
end

return M
