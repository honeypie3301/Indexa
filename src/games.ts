export type GameId = 'minecraft' | 'sims3';

export interface GameDefinition {
  id: GameId;
  label: string;
  dialWidthCh: number;
  emptySubtitle: string;
  warningNote?: string;
  browseLabel: string;
  locateLabel: string;
  idleStatus: string;
  supportsModApis: boolean;
  supportsZip: boolean;
  supportsDemo: boolean;
  supportsClientFilter: boolean;
}

/**
 * Dynamic registry of supported games.
 * Add a new entry here to extend the iOS dial picker and workspace automatically.
 */
export const GAME_REGISTRY: readonly GameDefinition[] = [
  {
    id: 'minecraft',
    label: 'Minecraft',
    dialWidthCh: 9.2,
    emptySubtitle:
      'Drop a Java 1.13+ world folder or .zip archive to parse level.dat, data/*.dat, and Anvil .mca chunks locally.',
    browseLabel: 'Browse Folder',
    locateLabel: 'Locate Saves',
    idleStatus: 'Ready to scan a Java 1.13+ save folder or .zip archive',
    supportsModApis: true,
    supportsZip: true,
    supportsDemo: true,
    supportsClientFilter: true,
  },
  {
    id: 'sims3',
    label: 'Sims 3',
    dialWidthCh: 6.4,
    emptySubtitle:
      'Drop or browse a .sims3 save folder or your Documents\\Electronic Arts\\The Sims 3 folder to parse DBPF containers locally.',
    warningNote:
      'Most accurate when your Documents\\Electronic Arts\\The Sims 3 folder (and Base Game/DLC install) is present — lets Indexa exclude official DLC and match CC TGIs to exact .package / .dbc / .ebc filenames.',
    browseLabel: 'Browse .sims3',
    locateLabel: 'Locate Saves',
    idleStatus: 'Ready to scan a The Sims 3 (.sims3) save or user folder',
    supportsModApis: false,
    supportsZip: false,
    supportsDemo: false,
    supportsClientFilter: false,
  },
] as const;

export function getGameDefinition(id: GameId): GameDefinition {
  return GAME_REGISTRY.find((g) => g.id === id) ?? GAME_REGISTRY[0];
}
