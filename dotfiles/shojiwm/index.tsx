// 入口：先加载默认配置，再应用 dotfiles/shojiwm/local.tsx 的覆盖。
import compositor from "./default";
import "./local";

export default compositor;
