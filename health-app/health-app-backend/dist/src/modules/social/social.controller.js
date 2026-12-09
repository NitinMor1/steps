"use strict";
var __decorate = (this && this.__decorate) || function (decorators, target, key, desc) {
    var c = arguments.length, r = c < 3 ? target : desc === null ? desc = Object.getOwnPropertyDescriptor(target, key) : desc, d;
    if (typeof Reflect === "object" && typeof Reflect.decorate === "function") r = Reflect.decorate(decorators, target, key, desc);
    else for (var i = decorators.length - 1; i >= 0; i--) if (d = decorators[i]) r = (c < 3 ? d(r) : c > 3 ? d(target, key, r) : d(target, key)) || r;
    return c > 3 && r && Object.defineProperty(target, key, r), r;
};
var __metadata = (this && this.__metadata) || function (k, v) {
    if (typeof Reflect === "object" && typeof Reflect.metadata === "function") return Reflect.metadata(k, v);
};
var __param = (this && this.__param) || function (paramIndex, decorator) {
    return function (target, key) { decorator(target, key, paramIndex); }
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.SocialController = void 0;
const common_1 = require("@nestjs/common");
const swagger_1 = require("@nestjs/swagger");
const current_user_decorator_1 = require("../../common/decorators/current-user.decorator");
const jwt_auth_guard_1 = require("../../common/guards/jwt-auth.guard");
const social_service_1 = require("./social.service");
let SocialController = class SocialController {
    constructor(socialService) {
        this.socialService = socialService;
    }
    getFriends(user) {
        return this.socialService.getFriends(user.id);
    }
    getFriendRequests(user) {
        return this.socialService.getFriendRequests(user.id);
    }
    searchUsers(user, q) {
        return this.socialService.searchUsers(user.id, q ?? '');
    }
    sendFriendRequest(user, body) {
        return this.socialService.sendFriendRequest(user.id, body.friendId);
    }
    respondFriendRequest(user, body) {
        return this.socialService.respondFriendRequest(user.id, body.requestId, body.action);
    }
    removeFriend(user, friendId) {
        return this.socialService.removeFriend(user.id, friendId);
    }
    sendReaction(user, body) {
        return this.socialService.sendReaction(user.id, body.activityId, body.receiverId, body.reaction);
    }
    getGroups(user) {
        return this.socialService.getUserGroups(user.id);
    }
    getGroupMembers(user, id) {
        return this.socialService.getGroupMembers(user.id, id);
    }
    getGroupLeaderboard(user, id) {
        return this.socialService.getGroupLeaderboard(user.id, id);
    }
    createGroup(user, body) {
        return this.socialService.createGroup(user.id, body);
    }
    joinGroup(user, body) {
        return this.socialService.joinGroupByCode(user.id, body.inviteCode);
    }
    addFriendToGroup(user, id, body) {
        return this.socialService.addFriendToGroup(user.id, id, body.friendId);
    }
    leaveGroup(user, id) {
        return this.socialService.leaveGroup(user.id, id);
    }
    getLeaderboard(user, scope, period, groupId) {
        return this.socialService.getLeaderboard(user.id, {
            scope,
            period,
            groupId,
        });
    }
    getActiveBattle(user, groupId) {
        return this.socialService.getActiveBattle(user.id, groupId);
    }
    startBattle(user, body) {
        return this.socialService.startGroupBattle(user.id, body.myGroupId, body.durationDays ?? 7);
    }
};
exports.SocialController = SocialController;
__decorate([
    (0, common_1.Get)('friends'),
    (0, swagger_1.ApiOperation)({ summary: 'Get accepted friends with today & weekly step progress' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getFriends", null);
__decorate([
    (0, common_1.Get)('friends/requests'),
    (0, swagger_1.ApiOperation)({ summary: 'Get incoming and outgoing friend requests' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getFriendRequests", null);
__decorate([
    (0, common_1.Get)('friends/search'),
    (0, swagger_1.ApiOperation)({ summary: 'Search app users to add as friends' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Query)('q')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "searchUsers", null);
__decorate([
    (0, common_1.Post)('friends/request'),
    (0, swagger_1.ApiOperation)({ summary: 'Send a friend request' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "sendFriendRequest", null);
__decorate([
    (0, common_1.Post)('friends/respond'),
    (0, swagger_1.ApiOperation)({ summary: 'Accept or decline a friend request' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "respondFriendRequest", null);
__decorate([
    (0, common_1.Delete)('friends/:friendId'),
    (0, swagger_1.ApiOperation)({ summary: 'Remove a friend' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('friendId')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "removeFriend", null);
__decorate([
    (0, common_1.Post)('react'),
    (0, swagger_1.ApiOperation)({ summary: 'Send a high-five or cheer to a friend' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "sendReaction", null);
__decorate([
    (0, common_1.Get)('groups'),
    (0, swagger_1.ApiOperation)({ summary: 'Get groups user belongs to' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getGroups", null);
__decorate([
    (0, common_1.Get)('groups/:id/members'),
    (0, swagger_1.ApiOperation)({ summary: 'Get members and live step progress in a group' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getGroupMembers", null);
__decorate([
    (0, common_1.Get)('groups/:id/leaderboard'),
    (0, swagger_1.ApiOperation)({ summary: 'Get live group leaderboard' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getGroupLeaderboard", null);
__decorate([
    (0, common_1.Post)('groups'),
    (0, swagger_1.ApiOperation)({ summary: 'Create private or public community group' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "createGroup", null);
__decorate([
    (0, common_1.Post)('groups/join'),
    (0, swagger_1.ApiOperation)({ summary: 'Join community group via invite code' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "joinGroup", null);
__decorate([
    (0, common_1.Post)('groups/:id/add-friend'),
    (0, swagger_1.ApiOperation)({ summary: 'Add a friend to a group' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __param(2, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "addFriendToGroup", null);
__decorate([
    (0, common_1.Post)('groups/:id/leave'),
    (0, swagger_1.ApiOperation)({ summary: 'Leave a community group' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Param)('id')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "leaveGroup", null);
__decorate([
    (0, common_1.Get)('leaderboard'),
    (0, swagger_1.ApiOperation)({ summary: 'Get dynamic global, group, or friends leaderboard' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Query)('scope')),
    __param(2, (0, common_1.Query)('period')),
    __param(3, (0, common_1.Query)('groupId')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String, String, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getLeaderboard", null);
__decorate([
    (0, common_1.Get)('battles/active'),
    (0, swagger_1.ApiOperation)({ summary: 'Get active step race and group battle' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Query)('groupId')),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, String]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "getActiveBattle", null);
__decorate([
    (0, common_1.Post)('battles/challenge'),
    (0, swagger_1.ApiOperation)({ summary: 'Start a 7-day group vs group step battle' }),
    __param(0, (0, current_user_decorator_1.CurrentUser)()),
    __param(1, (0, common_1.Body)()),
    __metadata("design:type", Function),
    __metadata("design:paramtypes", [Object, Object]),
    __metadata("design:returntype", void 0)
], SocialController.prototype, "startBattle", null);
exports.SocialController = SocialController = __decorate([
    (0, swagger_1.ApiTags)('social'),
    (0, swagger_1.ApiBearerAuth)(),
    (0, common_1.UseGuards)(jwt_auth_guard_1.JwtAuthGuard),
    (0, common_1.Controller)('social'),
    __metadata("design:paramtypes", [social_service_1.SocialService])
], SocialController);
//# sourceMappingURL=social.controller.js.map