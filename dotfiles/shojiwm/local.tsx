// 个人覆盖配置；默认配置在 ~/.config/shojiwm/src/default.tsx。
// 这里在默认配置之后执行，可用 COMPOSITOR API 覆盖对应设置。
import { COMPOSITOR } from "shoji_wm";
import { openWindowSwitcher } from "./default";

COMPOSITOR.cursor.configure({
  theme: "Adwaita",
  size: 24,
});

COMPOSITOR.key.bind("window-switcher-alt", "Alt+Tab", openWindowSwitcher);

COMPOSITOR.key.bind("terminal", "Super+Return", () => {
  COMPOSITOR.process.spawn({ command: ["ghostty"] });
});

// ShojiWM 没有 Hyprland 的 hyprctl，默认的 hyprshot 不可用；截图用 shotori。
const screenshotRegion = () => {
  COMPOSITOR.process.spawn({
    command: ["shotori"],
  });
};
const screenshotFullscreen = () => {
  COMPOSITOR.process.spawn({
    command: ["shotori", "full", "--full", "--clipboard"],
  });
};

COMPOSITOR.key.bind("screenshot", "Print", screenshotRegion);
COMPOSITOR.key.bind("screenshot-freeze", "Super+Print", screenshotFullscreen);

export default COMPOSITOR;
