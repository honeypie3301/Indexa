import { gzipSync } from 'fflate';
import { buildMcaArchive } from './mca';
import { encodeNbtCompound, nbt } from './nbtWriter';
import type { SaveFileEntry } from '../types';

const encoder = new TextEncoder();

export function createDemoSaveEntries(): SaveFileEntry[] {
  const levelDatRaw = encodeNbtCompound({
    Data: nbt.compound({
      LevelName: nbt.str('Eldergrove Survival'),
      DataVersion: nbt.int(3955),
      Version: nbt.compound({
        Name: nbt.str('1.21.1'),
        Id: nbt.int(3955),
      }),
      ServerBrands: nbt.list('string', [nbt.str('neoforge')]),
      DataPacks: nbt.compound({
        Enabled: nbt.list('string', [
          nbt.str('vanilla'),
          nbt.str('mod:create'),
          nbt.str('mod:ars_nouveau'),
          nbt.str('mod:farmersdelight'),
          nbt.str('mod:waystones'),
        ]),
        Disabled: nbt.list('string', []),
      }),
      WorldGenSettings: nbt.compound({
        dimensions: nbt.compound({
          'minecraft:overworld': nbt.compound({
            type: nbt.str('minecraft:overworld'),
          }),
          'alexscaves:magnetic_caves': nbt.compound({
            type: nbt.str('alexscaves:magnetic_caves'),
          }),
        }),
      }),
      GameRules: nbt.compound({
        doDaylightCycle: nbt.str('true'),
        'create:maxKineticSpeed': nbt.str('256'),
      }),
    }),
    fml: nbt.compound({
      LoadingModList: nbt.list('compound', [
        nbt.compound({ ModId: nbt.str('create'), ModVersion: nbt.str('6.0.2') }),
        nbt.compound({ ModId: nbt.str('ars_nouveau'), ModVersion: nbt.str('5.3.1') }),
        nbt.compound({ ModId: nbt.str('farmersdelight'), ModVersion: nbt.str('1.2.6') }),
        nbt.compound({ ModId: nbt.str('waystones'), ModVersion: nbt.str('21.1.4') }),
        nbt.compound({ ModId: nbt.str('sophisticatedbackpacks'), ModVersion: nbt.str('3.20.17') }),
        nbt.compound({ ModId: nbt.str('mr_dungeons_andtaverns'), ModVersion: nbt.str('4.4.4') }),
        nbt.compound({ ModId: nbt.str('jei'), ModVersion: nbt.str('19.21.0') }),
        nbt.compound({ ModId: nbt.str('sodium'), ModVersion: nbt.str('0.6.5') }),
        nbt.compound({ ModId: nbt.str('iris'), ModVersion: nbt.str('1.8.1') }),
        nbt.compound({ ModId: nbt.str('forgified_fabric_api'), ModVersion: nbt.str('0.107.0') }),
        nbt.compound({ ModId: nbt.str('fabric_api_base'), ModVersion: nbt.str('0.4.42') }),
        nbt.compound({ ModId: nbt.str('fabric_networking_api_v1'), ModVersion: nbt.str('4.3.0') }),
      ]),
    }),
  });

  // Pack fake ASCII resource-like strings into TAG_Long_Array to verify zero raw-byte false positives
  const fakePackedGarbage = encoder.encode('xyzzy:not_a_real_mod_block012345');
  const garbageLongs = new BigInt64Array(4);
  const garbageView = new DataView(fakePackedGarbage.buffer, fakePackedGarbage.byteOffset, 32);
  for (let i = 0; i < 4; i += 1) {
    garbageLongs[i] = garbageView.getBigInt64(i * 8, false);
  }

  const chunk0Raw = encodeNbtCompound({
    sections: nbt.list('compound', [
      nbt.compound({
        Y: nbt.byte(4),
        block_states: nbt.compound({
          palette: nbt.list('compound', [
            nbt.compound({ Name: nbt.str('minecraft:stone') }),
            nbt.compound({ Name: nbt.str('create:cogwheel') }),
            nbt.compound({ Name: nbt.str('create:mechanical_press') }),
            nbt.compound({ Name: nbt.str('farmersdelight:cooking_pot') }),
            nbt.compound({ Name: nbt.str('waystones:waystone') }),
          ]),
          data: nbt.longArray(garbageLongs),
        }),
        biomes: nbt.compound({
          palette: nbt.list('string', [
            nbt.str('minecraft:plains'),
            nbt.str('nova_structures:ancient_grove'),
          ]),
        }),
      }),
    ]),
    structures: nbt.compound({
      starts: nbt.compound({
        'nova_structures:illager_camp': nbt.compound({}),
      }),
      references: nbt.compound({}),
    }),
    block_ticks: nbt.list('compound', [
      nbt.compound({ i: nbt.str('create:belt') }),
    ]),
    fluid_ticks: nbt.list('compound', []),
    block_entities: nbt.list('compound', [
      nbt.compound({
        id: nbt.str('minecraft:chest'),
        Items: nbt.list('compound', [
          nbt.compound({ id: nbt.str('ars_nouveau:amplify_arrow'), Count: nbt.byte(16) }),
          nbt.compound({ id: nbt.str('farmersdelight:tomato'), Count: nbt.byte(8) }),
          nbt.compound({
            id: nbt.str('minecraft:shulker_box'),
            components: nbt.compound({
              'minecraft:container': nbt.list('compound', [
                nbt.compound({
                  item: nbt.compound({
                    id: nbt.str('mekanism:atomic_disassembler'),
                  }),
                }),
              ]),
              'minecraft:enchantments': nbt.compound({
                levels: nbt.compound({
                  'ars_nouveau:mana_boost': nbt.int(3),
                }),
              }),
            }),
          }),
        ]),
      }),
      nbt.compound({
        id: nbt.str('minecraft:barrel'),
        Items: nbt.list('compound', [
          nbt.compound({ id: nbt.str('botania:mana_pearl'), Count: nbt.byte(4) }),
        ]),
      }),
      nbt.compound({
        id: nbt.str('create:depot'),
        HeldItem: nbt.compound({
          Item: nbt.compound({
            id: nbt.str('create:precision_mechanism'),
          }),
        }),
      }),
    ]),
  });

  const entitiesChunkRaw = encodeNbtCompound({
    Entities: nbt.list('compound', [
      nbt.compound({
        id: nbt.str('minecraft:villager'),
        Offers: nbt.compound({
          Recipes: nbt.list('compound', [
            nbt.compound({
              buy: nbt.compound({ id: nbt.str('minecraft:emerald') }),
              sell: nbt.compound({ id: nbt.str('waystones:warp_stone') }),
            }),
          ]),
        }),
      }),
      nbt.compound({
        id: nbt.str('alexsmobs:crow'),
        HandItems: nbt.list('compound', [
          nbt.compound({ id: nbt.str('ars_nouveau:source_gem') }),
        ]),
      }),
    ]),
  });

  const poiChunkRaw = encodeNbtCompound({
    Sections: nbt.compound({
      '4': nbt.compound({
        Records: nbt.list('compound', [
          nbt.compound({ type: nbt.str('waystones:waystone_poi') }),
        ]),
      }),
    }),
  });

  const backpacksDat = gzipSync(
    encodeNbtCompound({
      data: nbt.compound({
        backpacks: nbt.list('compound', [
          nbt.compound({
            id: nbt.str('sophisticatedbackpacks:netherite_backpack'),
            contents: nbt.list('compound', [
              nbt.compound({ id: nbt.str('create:wrench') }),
              nbt.compound({ id: nbt.str('ars_nouveau:spell_book') }),
              nbt.compound({ id: nbt.str('quark:ancient_tome') }),
            ]),
          }),
        ]),
      }),
    })
  );

  const randomSeqDat = gzipSync(
    encodeNbtCompound({
      data: nbt.compound({
        sequences: nbt.compound({
          'mekanism:chests/factory_loot': nbt.compound({}),
          'farmersdelight:chests/fd_village_butcher': nbt.compound({}),
        }),
      }),
    })
  );

  const playerDat = gzipSync(
    encodeNbtCompound({
      Inventory: nbt.list('compound', [
        nbt.compound({ id: nbt.str('create:extendo_grip') }),
        nbt.compound({ id: nbt.str('sophisticatedbackpacks:backpack') }),
      ]),
      Dimension: nbt.str('minecraft:overworld'),
    })
  );

  const advancementsJson = JSON.stringify({
    'create:root': { criteria: { has_create: { conditions: {} } } },
    'farmersdelight:main/root': { criteria: { 'minecraft.mined': {} } },
    'supplementaries:adventure/globe': { done: true },
  });

  const statsJson = JSON.stringify({
    stats: {
      'minecraft:crafted': {
        'create:brass_casing': 24,
        'ars_nouveau:archwood_chest': 2,
      },
      'minecraft:mined': {
        'mekanism:osmium_ore': 19,
      },
    },
  });

  const regionMca = buildMcaArchive([chunk0Raw]);
  const entitiesMca = buildMcaArchive([entitiesChunkRaw]);
  const poiMca = buildMcaArchive([poiChunkRaw]);
  const levelDatGz = gzipSync(levelDatRaw);

  return [
    { path: 'level.dat', size: levelDatGz.byteLength, readBytes: async () => levelDatGz },
    { path: 'region/r.0.0.mca', size: regionMca.byteLength, readBytes: async () => regionMca },
    { path: 'entities/r.0.0.mca', size: entitiesMca.byteLength, readBytes: async () => entitiesMca },
    { path: 'poi/r.0.0.mca', size: poiMca.byteLength, readBytes: async () => poiMca },
    { path: 'data/sophisticatedbackpacks.dat', size: backpacksDat.byteLength, readBytes: async () => backpacksDat },
    { path: 'data/random_sequences.dat', size: randomSeqDat.byteLength, readBytes: async () => randomSeqDat },
    { path: 'playerdata/00000000-0000-0000-0000-000000000001.dat', size: playerDat.byteLength, readBytes: async () => playerDat },
    {
      path: 'advancements/00000000-0000-0000-0000-000000000001.json',
      size: advancementsJson.length,
      readBytes: async () => encoder.encode(advancementsJson),
    },
    {
      path: 'stats/00000000-0000-0000-0000-000000000001.json',
      size: statsJson.length,
      readBytes: async () => encoder.encode(statsJson),
    },
    { path: 'serverconfig/create-server.toml', size: 12, readBytes: async () => encoder.encode('# config\n') },
    { path: 'dimensions/alexscaves/magnetic_caves/region/r.0.0.mca', size: 0, readBytes: async () => new Uint8Array(0) },
    { path: 'DistantHorizons.sqlite', size: 1024, readBytes: async () => new Uint8Array(0) },
    { path: 'ftbquests/quests/chapters/start.snbt', size: 10, readBytes: async () => encoder.encode('{}') },
  ];
}
