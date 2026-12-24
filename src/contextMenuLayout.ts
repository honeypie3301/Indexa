export interface MenuPoint {
  x: number;
  y: number;
}

export interface MenuSize {
  width: number;
  height: number;
}

export function clampMenuPosition(
  anchor: MenuPoint,
  menu: MenuSize,
  viewport: MenuSize,
  margin = 8
): MenuPoint {
  let x = anchor.x;
  let y = anchor.y;

  if (x + menu.width + margin > viewport.width) {
    x = anchor.x - menu.width;
  }
  if (y + menu.height + margin > viewport.height) {
    y = anchor.y - menu.height;
  }

  const maxX = Math.max(margin, viewport.width - menu.width - margin);
  const maxY = Math.max(margin, viewport.height - menu.height - margin);

  return {
    x: Math.min(Math.max(x, margin), maxX),
    y: Math.min(Math.max(y, margin), maxY),
  };
}
