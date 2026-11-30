"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const client_1 = require("@prisma/client");
const prisma = new client_1.PrismaClient();
const badges = [
    { slug: 'badge_5k', name: 'First 5K', description: 'Walked your first 5,000 daily steps', icon: 'directions_walk', category: 'MILESTONE' },
    { slug: 'badge_10k', name: '10K Warrior', description: 'Walked 10,000 steps in a single day', icon: 'military_tech', category: 'MILESTONE' },
    { slug: 'badge_streak', name: '7-Day Streak', description: 'Met your daily step goal 7 days in a row', icon: 'local_fire_department', category: 'CONSISTENCY' },
    { slug: 'badge_weekend', name: 'Weekend Warrior', description: 'Crushed 20,000 steps over a single weekend', icon: 'flash_on', category: 'RECORD' },
    { slug: 'badge_trophy', name: 'Battle Victor', description: 'Lead your team to victory in a squad clash', icon: 'emoji_events', category: 'BATTLE' },
    { slug: 'badge_night', name: 'Night Walker', description: 'Logged 3,000+ steps under the stars', icon: 'bedtime', category: 'CONSISTENCY' },
];
async function main() {
    console.log('🌱 Seeding fitness badges...');
    for (const badge of badges) {
        const existing = await prisma.badge.findUnique({ where: { slug: badge.slug } });
        if (!existing) {
            await prisma.badge.create({ data: badge });
        }
    }
    console.log(`✅ Seeded ${badges.length} fitness badges`);
}
main().catch(console.error).finally(() => prisma.$disconnect());
//# sourceMappingURL=seed.js.map