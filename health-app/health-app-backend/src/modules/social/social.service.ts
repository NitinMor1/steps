import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { PrismaService } from '../../database/prisma.service';

export type LeaderboardScope = 'global' | 'group' | 'friends';
export type LeaderboardPeriod = 'today' | 'week' | 'all';

@Injectable()
export class SocialService {
  constructor(private prisma: PrismaService) {}

  private toDateOnly(dateInput?: string | Date): Date {
    if (dateInput instanceof Date) {
      const y = dateInput.getFullYear();
      const m = String(dateInput.getMonth() + 1).padStart(2, '0');
      const d = String(dateInput.getDate()).padStart(2, '0');
      return new Date(`${y}-${m}-${d}T00:00:00.000Z`);
    }
    return this.toDateOnly(new Date());
  }

  private daysAgoDate(days: number): Date {
    const d = new Date();
    d.setDate(d.getDate() - days);
    return this.toDateOnly(d);
  }

  private formatLastActive(updatedAt?: Date | null): string {
    if (!updatedAt) return 'No activity yet';
    const diffMs = Date.now() - updatedAt.getTime();
    const diffMin = Math.floor(diffMs / 60000);
    if (diffMin < 2) return 'Just now';
    if (diffMin < 60) return `${diffMin}m ago`;
    const diffHr = Math.floor(diffMin / 60);
    if (diffHr < 24) return `${diffHr}h ago`;
    const diffDays = Math.floor(diffHr / 24);
    return `${diffDays}d ago`;
  }

  private async getUserStepTotals(
    userIds: string[],
    sinceDate?: Date,
  ): Promise<Map<string, { steps: number; latestActivityId?: string; latestUpdatedAt?: Date }>> {
    const result = new Map<
      string,
      { steps: number; latestActivityId?: string; latestUpdatedAt?: Date }
    >();
    if (userIds.length === 0) return result;

    const activities = await this.prisma.activitySummary.findMany({
      where: {
        userId: { in: userIds },
        ...(sinceDate ? { date: { gte: sinceDate } } : {}),
      },
      orderBy: { date: 'desc' },
      select: {
        id: true,
        userId: true,
        steps: true,
        date: true,
        updatedAt: true,
      },
    });

    for (const act of activities) {
      const existing = result.get(act.userId);
      if (!existing) {
        result.set(act.userId, {
          steps: act.steps,
          latestActivityId: act.id,
          latestUpdatedAt: act.updatedAt,
        });
      } else {
        existing.steps += act.steps;
      }
    }

    return result;
  }

  private async getAcceptedFriendIds(userId: string): Promise<string[]> {
    const friendships = await this.prisma.friendship.findMany({
      where: {
        status: 'ACCEPTED',
        OR: [{ userId }, { friendId: userId }],
      },
      select: { userId: true, friendId: true },
    });
    return friendships.map((f) => (f.userId === userId ? f.friendId : f.userId));
  }

  // ─── Friends & Requests ─────────────────────────────────────────────────────
  async getFriends(userId: string) {
    const today = this.toDateOnly();
    const weekStart = this.daysAgoDate(6);

    const friendships = await this.prisma.friendship.findMany({
      where: {
        status: 'ACCEPTED',
        OR: [{ userId }, { friendId: userId }],
      },
      include: {
        user: {
          include: {
            profile: true,
            gamification: true,
            goals: { where: { metric: 'STEPS', isActive: true }, take: 1 },
          },
        },
        friend: {
          include: {
            profile: true,
            gamification: true,
            goals: { where: { metric: 'STEPS', isActive: true }, take: 1 },
          },
        },
      },
    });

    const friendUsers = friendships.map((f) =>
      f.userId === userId ? f.friend : f.user,
    );
    const friendIds = friendUsers.map((u) => u.id);

    const [todayMap, weekMap] = await Promise.all([
      this.getUserStepTotals(friendIds, today),
      this.getUserStepTotals(friendIds, weekStart),
    ]);

    const friends = friendUsers.map((target) => {
      const todayData = todayMap.get(target.id);
      const weekData = weekMap.get(target.id);
      const dailyGoal = Math.round(target.goals[0]?.target ?? 10000);
      const todaySteps = todayData?.steps ?? 0;

      return {
        id: target.id,
        name: target.profile?.name || 'Fellow Walker',
        avatarUrl: target.profile?.avatarUrl ?? null,
        level: target.gamification?.level ?? 1,
        title: target.profile?.title || 'Walker',
        todaySteps,
        weeklySteps: weekData?.steps ?? 0,
        dailyGoal,
        progress: dailyGoal > 0 ? Math.min(1, todaySteps / dailyGoal) : 0,
        streak: target.gamification?.currentStreak ?? 0,
        todayActivityId: todayData?.latestActivityId ?? null,
        lastActive: this.formatLastActive(todayData?.latestUpdatedAt),
      };
    });

    return friends.sort((a, b) => b.todaySteps - a.todaySteps);
  }

  async getFriendRequests(userId: string) {
    const [incoming, outgoing] = await Promise.all([
      this.prisma.friendship.findMany({
        where: { friendId: userId, status: 'PENDING' },
        include: {
          user: { include: { profile: true, gamification: true } },
        },
        orderBy: { createdAt: 'desc' },
      }),
      this.prisma.friendship.findMany({
        where: { userId, status: 'PENDING' },
        include: {
          friend: { include: { profile: true, gamification: true } },
        },
        orderBy: { createdAt: 'desc' },
      }),
    ]);

    return {
      incoming: incoming.map((r) => ({
        requestId: r.id,
        userId: r.user.id,
        name: r.user.profile?.name || 'Walker',
        avatarUrl: r.user.profile?.avatarUrl ?? null,
        level: r.user.gamification?.level ?? 1,
        title: r.user.profile?.title || 'Walker',
        createdAt: r.createdAt,
      })),
      outgoing: outgoing.map((r) => ({
        requestId: r.id,
        userId: r.friend.id,
        name: r.friend.profile?.name || 'Walker',
        avatarUrl: r.friend.profile?.avatarUrl ?? null,
        level: r.friend.gamification?.level ?? 1,
        title: r.friend.profile?.title || 'Walker',
        createdAt: r.createdAt,
      })),
    };
  }

  async searchUsers(userId: string, query: string) {
    const q = (query || '').trim();
    const users = await this.prisma.user.findMany({
      where: {
        id: { not: userId },
        isActive: true,
        ...(q.length > 0
          ? {
              OR: [
                { profile: { name: { contains: q, mode: 'insensitive' } } },
                { email: { contains: q, mode: 'insensitive' } },
              ],
            }
          : {}),
      },
      include: {
        profile: true,
        gamification: true,
      },
      take: 20,
      orderBy: { createdAt: 'desc' },
    });

    const userIds = users.map((u) => u.id);
    const [friendships, todayMap] = await Promise.all([
      this.prisma.friendship.findMany({
        where: {
          OR: [
            { userId, friendId: { in: userIds } },
            { friendId: userId, userId: { in: userIds } },
          ],
        },
      }),
      this.getUserStepTotals(userIds, this.toDateOnly()),
    ]);

    return users.map((u) => {
      const rel = friendships.find(
        (f) =>
          (f.userId === userId && f.friendId === u.id) ||
          (f.friendId === userId && f.userId === u.id),
      );
      let friendshipStatus: 'NONE' | 'ACCEPTED' | 'PENDING_SENT' | 'PENDING_RECEIVED' =
        'NONE';
      if (rel) {
        if (rel.status === 'ACCEPTED') friendshipStatus = 'ACCEPTED';
        else if (rel.status === 'PENDING') {
          friendshipStatus =
            rel.userId === userId ? 'PENDING_SENT' : 'PENDING_RECEIVED';
        }
      }

      return {
        id: u.id,
        name: u.profile?.name || 'Walker',
        avatarUrl: u.profile?.avatarUrl ?? null,
        level: u.gamification?.level ?? 1,
        title: u.profile?.title || 'Walker',
        todaySteps: todayMap.get(u.id)?.steps ?? 0,
        friendshipStatus,
        requestId: rel?.id ?? null,
      };
    });
  }

  async sendFriendRequest(userId: string, friendId: string) {
    if (!friendId || friendId === userId) {
      throw new BadRequestException('Invalid friend user');
    }

    const target = await this.prisma.user.findUnique({ where: { id: friendId } });
    if (!target) throw new NotFoundException('User not found');

    const existing = await this.prisma.friendship.findFirst({
      where: {
        OR: [
          { userId, friendId },
          { userId: friendId, friendId: userId },
        ],
      },
    });

    if (existing) {
      if (existing.status === 'ACCEPTED') {
        return { status: 'ACCEPTED', message: 'Already friends' };
      }
      if (existing.userId === friendId && existing.status === 'PENDING') {
        await this.prisma.friendship.update({
          where: { id: existing.id },
          data: { status: 'ACCEPTED' },
        });
        return { status: 'ACCEPTED', message: 'Friend request accepted' };
      }
      return { status: 'PENDING', message: 'Friend request already sent' };
    }

    const created = await this.prisma.friendship.create({
      data: { userId, friendId, status: 'PENDING' },
    });
    return { status: created.status, requestId: created.id };
  }

  async respondFriendRequest(
    userId: string,
    requestId: string,
    action: 'ACCEPT' | 'DECLINE',
  ) {
    const req = await this.prisma.friendship.findUnique({
      where: { id: requestId },
    });
    if (!req || req.friendId !== userId) {
      throw new NotFoundException('Friend request not found');
    }

    if (action === 'ACCEPT') {
      await this.prisma.friendship.update({
        where: { id: requestId },
        data: { status: 'ACCEPTED' },
      });
      return { status: 'ACCEPTED' };
    }

    await this.prisma.friendship.delete({ where: { id: requestId } });
    return { status: 'DECLINED' };
  }

  async removeFriend(userId: string, friendId: string) {
    await this.prisma.friendship.deleteMany({
      where: {
        OR: [
          { userId, friendId },
          { userId: friendId, friendId: userId },
        ],
      },
    });
    return { removed: true };
  }

  async sendReaction(
    senderId: string,
    activityId: string | undefined,
    receiverId: string,
    reaction: string,
  ) {
    let targetActivityId = activityId;
    if (!targetActivityId) {
      const latest = await this.prisma.activitySummary.findFirst({
        where: { userId: receiverId },
        orderBy: { date: 'desc' },
        select: { id: true },
      });
      if (!latest) {
        return { sent: true, reaction: reaction || 'HIGH_FIVE', note: 'No activity row yet' };
      }
      targetActivityId = latest.id;
    }

    return this.prisma.activityReaction.create({
      data: {
        senderId,
        receiverId,
        activityId: targetActivityId,
        reaction: reaction || 'HIGH_FIVE',
      },
    });
  }

  // ─── Groups ─────────────────────────────────────────────────────────────────
  async getUserGroups(userId: string) {
    const today = this.toDateOnly();
    const weekStart = this.daysAgoDate(6);

    const groups = await this.prisma.communityGroup.findMany({
      where: {
        members: { some: { userId } },
      },
      include: {
        members: {
          include: {
            user: {
              include: {
                profile: true,
                gamification: true,
              },
            },
          },
        },
      },
      orderBy: { createdAt: 'desc' },
    });

    const allMemberIds = Array.from(
      new Set(groups.flatMap((g) => g.members.map((m) => m.userId))),
    );
    const [todayMap, weekMap] = await Promise.all([
      this.getUserStepTotals(allMemberIds, today),
      this.getUserStepTotals(allMemberIds, weekStart),
    ]);

    return groups.map((g) => {
      let weeklySteps = 0;
      let todaySteps = 0;
      let leaderName = '—';
      let leaderSteps = -1;

      for (const m of g.members) {
        const mToday = todayMap.get(m.userId)?.steps ?? 0;
        const mWeek = weekMap.get(m.userId)?.steps ?? 0;
        todaySteps += mToday;
        weeklySteps += mWeek;
        if (mWeek > leaderSteps) {
          leaderSteps = mWeek;
          leaderName = m.user.profile?.name || 'Walker';
        }
      }

      const myMembership = g.members.find((m) => m.userId === userId);

      return {
        id: g.id,
        name: g.name,
        description: g.description ?? '',
        inviteCode: g.inviteCode,
        isPrivate: g.isPrivate,
        todaySteps,
        weeklySteps,
        totalTrophies: g.totalTrophies,
        membersCount: g.members.length,
        isUserMember: true,
        role: myMembership?.role ?? 'MEMBER',
        leaderName,
        leaderSteps: Math.max(0, leaderSteps),
      };
    });
  }

  async getGroupMembers(userId: string, groupId: string) {
    const group = await this.prisma.communityGroup.findUnique({
      where: { id: groupId },
      include: {
        members: {
          include: {
            user: {
              include: {
                profile: true,
                gamification: true,
                goals: { where: { metric: 'STEPS', isActive: true }, take: 1 },
              },
            },
          },
        },
      },
    });
    if (!group) throw new NotFoundException('Group not found');

    const isMember = group.members.some((m) => m.userId === userId);
    if (group.isPrivate && !isMember) {
      throw new ForbiddenException('You are not a member of this private group');
    }

    const memberIds = group.members.map((m) => m.userId);
    const [todayMap, weekMap] = await Promise.all([
      this.getUserStepTotals(memberIds, this.toDateOnly()),
      this.getUserStepTotals(memberIds, this.daysAgoDate(6)),
    ]);

    return group.members
      .map((m) => {
        const todaySteps = todayMap.get(m.userId)?.steps ?? 0;
        const weeklySteps = weekMap.get(m.userId)?.steps ?? 0;
        const dailyGoal = Math.round(m.user.goals[0]?.target ?? 10000);
        return {
          userId: m.userId,
          name: m.user.profile?.name || 'Walker',
          avatarUrl: m.user.profile?.avatarUrl ?? null,
          level: m.user.gamification?.level ?? 1,
          title: m.user.profile?.title || 'Walker',
          role: m.role,
          todaySteps,
          weeklySteps,
          dailyGoal,
          progress: dailyGoal > 0 ? Math.min(1, todaySteps / dailyGoal) : 0,
          streak: m.user.gamification?.currentStreak ?? 0,
          isYou: m.userId === userId,
        };
      })
      .sort((a, b) => b.todaySteps - a.todaySteps);
  }

  async createGroup(
    userId: string,
    data: { name: string; description?: string; isPrivate?: boolean },
  ) {
    const cleanName = (data.name || '').trim();
    if (cleanName.length < 2) {
      throw new BadRequestException('Group name must be at least 2 characters');
    }
    const prefix = cleanName.replace(/[^a-zA-Z0-9]/g, '').slice(0, 4).toUpperCase() || 'STEP';
    const inviteCode = `${prefix}${Math.floor(1000 + Math.random() * 9000)}`;

    return this.prisma.communityGroup.create({
      data: {
        name: cleanName,
        description: data.description?.trim() || null,
        inviteCode,
        isPrivate: data.isPrivate ?? false,
        members: {
          create: {
            userId,
            role: 'OWNER',
          },
        },
      },
    });
  }

  async joinGroupByCode(userId: string, inviteCode: string) {
    const code = (inviteCode || '').trim().toUpperCase();
    if (!code) throw new BadRequestException('Invite code is required');

    const group = await this.prisma.communityGroup.findUnique({
      where: { inviteCode: code },
    });
    if (!group) throw new BadRequestException('Invalid community invite code');

    await this.prisma.groupMember.upsert({
      where: { groupId_userId: { groupId: group.id, userId } },
      create: { groupId: group.id, userId, role: 'MEMBER' },
      update: {},
    });

    return { joined: true, groupId: group.id, name: group.name };
  }

  async addFriendToGroup(userId: string, groupId: string, friendId: string) {
    const membership = await this.prisma.groupMember.findUnique({
      where: { groupId_userId: { groupId, userId } },
    });
    if (!membership) {
      throw new ForbiddenException('You must be a member of this group');
    }

    const friendUser = await this.prisma.user.findUnique({ where: { id: friendId } });
    if (!friendUser) throw new NotFoundException('Friend not found');

    await this.prisma.groupMember.upsert({
      where: { groupId_userId: { groupId, userId: friendId } },
      create: { groupId, userId: friendId, role: 'MEMBER' },
      update: {},
    });
    return { added: true };
  }

  async leaveGroup(userId: string, groupId: string) {
    await this.prisma.groupMember.deleteMany({
      where: { groupId, userId },
    });
    const remaining = await this.prisma.groupMember.count({ where: { groupId } });
    if (remaining === 0) {
      await this.prisma.communityGroup.delete({ where: { id: groupId } });
    }
    return { left: true };
  }

  // ─── Dynamic Leaderboard (Global / Group / Friends) ─────────────────────────
  async getLeaderboard(
    userId: string,
    params: {
      scope?: LeaderboardScope;
      period?: LeaderboardPeriod;
      groupId?: string;
    },
  ) {
    const scope: LeaderboardScope = params.scope || 'global';
    const period: LeaderboardPeriod = params.period || 'week';

    const sinceDate =
      period === 'today'
        ? this.toDateOnly()
        : period === 'week'
          ? this.daysAgoDate(6)
          : undefined;

    let targetUserIds: string[] = [];
    let groupName: string | null = null;

    if (scope === 'group') {
      let targetGroupId = params.groupId;
      if (!targetGroupId) {
        const firstGroup = await this.prisma.groupMember.findFirst({
          where: { userId },
          select: { groupId: true },
        });
        targetGroupId = firstGroup?.groupId;
      }

      if (targetGroupId) {
        const group = await this.prisma.communityGroup.findUnique({
          where: { id: targetGroupId },
          include: { members: { select: { userId: true } } },
        });
        if (group) {
          groupName = group.name;
          targetUserIds = group.members.map((m) => m.userId);
        }
      }
      if (!targetUserIds.includes(userId)) {
        targetUserIds.push(userId);
      }
    } else if (scope === 'friends') {
      const friendIds = await this.getAcceptedFriendIds(userId);
      targetUserIds = Array.from(new Set([userId, ...friendIds]));
    } else {
      // Global: all active users in the app
      const activeUsers = await this.prisma.user.findMany({
        where: { isActive: true },
        select: { id: true },
      });
      targetUserIds = activeUsers.map((u) => u.id);
    }

    const [users, stepMap] = await Promise.all([
      this.prisma.user.findMany({
        where: { id: { in: targetUserIds } },
        include: {
          profile: true,
          gamification: true,
          goals: { where: { metric: 'STEPS', isActive: true }, take: 1 },
        },
      }),
      this.getUserStepTotals(targetUserIds, sinceDate),
    ]);

    const ranked = users
      .map((u) => {
        const steps = stepMap.get(u.id)?.steps ?? 0;
        const dailyGoal = Math.round(u.goals[0]?.target ?? 10000);
        return {
          userId: u.id,
          name: u.profile?.name || 'Walker',
          avatarUrl: u.profile?.avatarUrl ?? null,
          level: u.gamification?.level ?? 1,
          title: u.profile?.title || 'Walker',
          streak: u.gamification?.currentStreak ?? 0,
          dailyGoal,
          steps,
          isYou: u.id === userId,
        };
      })
      .sort((a, b) => b.steps - a.steps || b.level - a.level);

    const entriesWithRank = ranked.map((entry, idx) => ({
      rank: idx + 1,
      ...entry,
    }));

    const myEntry = entriesWithRank.find((e) => e.isYou) ?? null;
    const leader = entriesWithRank[0] ?? null;

    let leaderGapText = 'Start walking to claim the #1 spot!';
    if (leader && myEntry) {
      if (myEntry.rank === 1) {
        leaderGapText =
          entriesWithRank.length > 1
            ? `You are #1! Leading by ${(myEntry.steps - entriesWithRank[1].steps).toLocaleString()} steps.`
            : 'You are #1 on the board!';
      } else {
        const diff = leader.steps - myEntry.steps;
        leaderGapText = `${leader.name} leads with ${leader.steps.toLocaleString()} steps — ${diff.toLocaleString()} steps ahead of you.`;
      }
    }

    return {
      scope,
      period,
      groupName,
      totalParticipants: entriesWithRank.length,
      leaderGapText,
      myEntry,
      entries: entriesWithRank.slice(0, 50),
    };
  }

  async getGroupLeaderboard(userId: string, groupId: string) {
    const res = await this.getLeaderboard(userId, {
      scope: 'group',
      period: 'week',
      groupId,
    });
    return res.entries;
  }

  // ─── Step Battles & Friend Step Games ───────────────────────────────────────
  async getActiveBattle(userId: string, groupId?: string) {
    const today = this.toDateOnly();
    const weekStart = this.daysAgoDate(6);

    // 1. Build Friend / Group "Max Steps Game" (real-time who has max steps today)
    const friendIds = await this.getAcceptedFriendIds(userId);
    let gameUserIds = Array.from(new Set([userId, ...friendIds]));
    let gameTitle = 'Friends Step Race';

    if (groupId) {
      const grp = await this.prisma.communityGroup.findUnique({
        where: { id: groupId },
        include: { members: { select: { userId: true } } },
      });
      if (grp) {
        gameTitle = `${grp.name} Step Race`;
        gameUserIds = grp.members.map((m) => m.userId);
      }
    }

    const [gameUsers, todayMap, weekMap] = await Promise.all([
      this.prisma.user.findMany({
        where: { id: { in: gameUserIds } },
        include: {
          profile: true,
          gamification: true,
          goals: { where: { metric: 'STEPS', isActive: true }, take: 1 },
        },
      }),
      this.getUserStepTotals(gameUserIds, today),
      this.getUserStepTotals(gameUserIds, weekStart),
    ]);

    const raceStandings = gameUsers
      .map((u) => {
        const todaySteps = todayMap.get(u.id)?.steps ?? 0;
        const weeklySteps = weekMap.get(u.id)?.steps ?? 0;
        const dailyGoal = Math.round(u.goals[0]?.target ?? 10000);
        return {
          userId: u.id,
          name: u.profile?.name || 'Walker',
          avatarUrl: u.profile?.avatarUrl ?? null,
          level: u.gamification?.level ?? 1,
          todaySteps,
          weeklySteps,
          dailyGoal,
          progress: dailyGoal > 0 ? Math.min(1, todaySteps / dailyGoal) : 0,
          isYou: u.id === userId,
        };
      })
      .sort((a, b) => b.todaySteps - a.todaySteps);

    const maxStepsToday = raceStandings[0]?.todaySteps ?? 0;
    const raceWithRatio = raceStandings.map((s, idx) => ({
      rank: idx + 1,
      ...s,
      ratioOfLeader: maxStepsToday > 0 ? s.todaySteps / maxStepsToday : 0,
    }));

    // 2. Check for an active Group vs Group battle in DB
    const userGroupRows = await this.prisma.groupMember.findMany({
      where: { userId },
      select: { groupId: true },
    });
    const myGroupIds = userGroupRows.map((g) => g.groupId);

    let groupBattle: Record<string, unknown> | null = null;
    if (myGroupIds.length > 0) {
      const activeBattle = await this.prisma.groupBattle.findFirst({
        where: {
          status: 'ACTIVE',
          endsAt: { gt: new Date() },
          OR: [{ teamAId: { in: myGroupIds } }, { teamBId: { in: myGroupIds } }],
        },
        include: {
          teamA: { include: { members: { include: { user: { include: { profile: true } } } } } },
          teamB: { include: { members: { include: { user: { include: { profile: true } } } } } },
        },
        orderBy: { createdAt: 'desc' },
      });

      if (activeBattle) {
        const teamAIds = activeBattle.teamA.members.map((m) => m.userId);
        const teamBIds = activeBattle.teamB.members.map((m) => m.userId);
        const [mapA, mapB] = await Promise.all([
          this.getUserStepTotals(teamAIds, activeBattle.startsAt),
          this.getUserStepTotals(teamBIds, activeBattle.startsAt),
        ]);

        const computeTeam = (
          group: typeof activeBattle.teamA,
          stepTotals: Map<string, { steps: number }>,
        ) => {
          let total = 0;
          let mvpName = '—';
          let mvpSteps = -1;
          for (const m of group.members) {
            const s = stepTotals.get(m.userId)?.steps ?? 0;
            total += s;
            if (s > mvpSteps) {
              mvpSteps = s;
              mvpName = m.user.profile?.name || 'Walker';
            }
          }
          return {
            id: group.id,
            name: group.name,
            weeklySteps: total,
            mvp: mvpSteps >= 0 ? `${mvpName} (${mvpSteps.toLocaleString()} steps)` : 'No steps yet',
            badge: `${group.totalTrophies} Trophies`,
          };
        };

        const teamA = computeTeam(activeBattle.teamA, mapA);
        const teamB = computeTeam(activeBattle.teamB, mapB);
        const userInA = myGroupIds.includes(activeBattle.teamAId);
        const endsInHours = Math.max(
          1,
          Math.ceil((activeBattle.endsAt.getTime() - Date.now()) / 3600000),
        );

        groupBattle = {
          id: activeBattle.id,
          title: 'Squad Clash',
          status: activeBattle.status,
          endsInHours,
          teamA,
          teamB,
          userTeam: userInA ? activeBattle.teamAId : activeBattle.teamBId,
          stepDifference: Math.abs(teamA.weeklySteps - teamB.weeklySteps),
          rewardXp: 500,
          rewardBadge: 'Weekly Battle Champion Trophy',
        };
      }
    }

    return {
      raceTitle: gameTitle,
      raceStandings: raceWithRatio,
      groupBattle,
      hasGroups: myGroupIds.length > 0,
    };
  }

  async startGroupBattle(
    userId: string,
    myGroupId: string,
    durationDays = 7,
  ) {
    const membership = await this.prisma.groupMember.findUnique({
      where: { groupId_userId: { groupId: myGroupId, userId } },
    });
    if (!membership) {
      throw new ForbiddenException('You must belong to the group to start a battle');
    }

    const existing = await this.prisma.groupBattle.findFirst({
      where: {
        status: 'ACTIVE',
        endsAt: { gt: new Date() },
        OR: [{ teamAId: myGroupId }, { teamBId: myGroupId }],
      },
    });
    if (existing) {
      throw new BadRequestException('Your group already has an active battle');
    }

    const opponent = await this.prisma.communityGroup.findFirst({
      where: {
        id: { not: myGroupId },
      },
      orderBy: { weeklySteps: 'desc' },
    });
    if (!opponent) {
      throw new BadRequestException('No opponent groups available yet — invite friends to create another group!');
    }

    const startsAt = this.toDateOnly();
    const endsAt = new Date(startsAt.getTime() + durationDays * 86400000);

    return this.prisma.groupBattle.create({
      data: {
        teamAId: myGroupId,
        teamBId: opponent.id,
        startsAt,
        endsAt,
        status: 'ACTIVE',
      },
    });
  }
}
