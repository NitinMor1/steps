"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const client_1 = require("@prisma/client");
const prisma = new client_1.PrismaClient();
const indianFoods = [
    { name: 'Roti (Chapati)', calories: 71, protein: 2.7, carbs: 14.9, fat: 0.4, servingG: 40 },
    { name: 'Dal (Cooked)', calories: 116, protein: 7.6, carbs: 20.1, fat: 0.4, servingG: 100 },
    { name: 'Rice (Cooked)', calories: 130, protein: 2.7, carbs: 28.2, fat: 0.3, servingG: 100 },
    { name: 'Paneer', calories: 265, protein: 18.3, carbs: 1.2, fat: 20.8, servingG: 100 },
    { name: 'Poha', calories: 76, protein: 1.1, carbs: 17.3, fat: 0.1, servingG: 100 },
    { name: 'Idli', calories: 39, protein: 2.0, carbs: 8.2, fat: 0.2, servingG: 39 },
    { name: 'Dosa', calories: 168, protein: 3.9, carbs: 29.6, fat: 4.0, servingG: 86 },
    { name: 'Paratha (Plain)', calories: 257, protein: 5.8, carbs: 36.1, fat: 10.0, servingG: 100 },
    { name: 'Rajma (Cooked)', calories: 143, protein: 9.8, carbs: 26.0, fat: 0.5, servingG: 100 },
    { name: 'Chole (Chickpea curry)', calories: 164, protein: 8.9, carbs: 27.4, fat: 2.6, servingG: 100 },
    { name: 'Curd (Dahi)', calories: 61, protein: 3.1, carbs: 4.7, fat: 3.3, servingG: 100 },
    { name: 'Sambar', calories: 55, protein: 3.2, carbs: 9.0, fat: 1.0, servingG: 100 },
    { name: 'Upma', calories: 160, protein: 3.3, carbs: 25.6, fat: 5.1, servingG: 100 },
    { name: 'Palak Paneer', calories: 174, protein: 9.9, carbs: 7.1, fat: 12.4, servingG: 100 },
    { name: 'Chicken Curry', calories: 243, protein: 24.3, carbs: 6.2, fat: 13.5, servingG: 100 },
    { name: 'Egg (Boiled)', calories: 77, protein: 6.3, carbs: 0.6, fat: 5.3, servingG: 50 },
    { name: 'Banana', calories: 89, protein: 1.1, carbs: 22.8, fat: 0.3, servingG: 118 },
    { name: 'Apple', calories: 52, protein: 0.3, carbs: 13.8, fat: 0.2, servingG: 182 },
    { name: 'Milk (Full fat)', calories: 61, protein: 3.2, carbs: 4.8, fat: 3.3, servingG: 100 },
    { name: 'Oats (Cooked)', calories: 71, protein: 2.5, carbs: 12.0, fat: 1.4, servingG: 100 }
];
async function main() {
    console.log('🌱 Seeding database...');
    for (const food of indianFoods) {
        const existing = await prisma.foodItem.findFirst({ where: { name: food.name } });
        if (!existing) {
            await prisma.foodItem.create({ data: food });
        }
    }
    console.log(`✅ Seeded ${indianFoods.length} food items`);
}
main().catch(console.error).finally(() => prisma.$disconnect());
//# sourceMappingURL=seed.js.map