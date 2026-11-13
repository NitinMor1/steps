import { PrismaService } from '../../database/prisma.service';
export declare class NutritionService {
    private prisma;
    constructor(prisma: PrismaService);
    searchFood(query: string): Promise<{
        id: string;
        name: string;
        brand: string | null;
        calories: number;
        protein: number;
        carbs: number;
        fat: number;
        fiber: number;
        servingG: number | null;
        isCustom: boolean;
        createdAt: Date;
    }[]>;
    logMeal(userId: string, data: any): Promise<{
        items: ({
            food: {
                id: string;
                name: string;
                brand: string | null;
                calories: number;
                protein: number;
                carbs: number;
                fat: number;
                fiber: number;
                servingG: number | null;
                isCustom: boolean;
                createdAt: Date;
            };
        } & {
            id: string;
            unit: string;
            quantity: number;
            foodId: string;
            mealId: string;
        })[];
    } & {
        id: string;
        createdAt: Date;
        type: import(".prisma/client").$Enums.MealType;
        userId: string;
        notes: string | null;
        loggedAt: Date;
    }>;
    getToday(userId: string): Promise<{
        meals: ({
            items: ({
                food: {
                    id: string;
                    name: string;
                    brand: string | null;
                    calories: number;
                    protein: number;
                    carbs: number;
                    fat: number;
                    fiber: number;
                    servingG: number | null;
                    isCustom: boolean;
                    createdAt: Date;
                };
            } & {
                id: string;
                unit: string;
                quantity: number;
                foodId: string;
                mealId: string;
            })[];
        } & {
            id: string;
            createdAt: Date;
            type: import(".prisma/client").$Enums.MealType;
            userId: string;
            notes: string | null;
            loggedAt: Date;
        })[];
        summary: {
            totalCalories: number;
            totalProtein: number;
            totalCarbs: number;
            totalFat: number;
        };
    }>;
}
