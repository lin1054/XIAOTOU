// The old Markdown exporter must not recreate a second copy of the runtime data.
throw new Error('Runtime data now lives in map/script/xlsx.lua. Use: node tools/import-tab-data.mjs "<reference scripts/tab folder>"');
