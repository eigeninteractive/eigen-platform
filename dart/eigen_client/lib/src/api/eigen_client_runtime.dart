import 'package:dio/dio.dart';
import 'package:eigen_api/eigen_api.dart';

import '../repositories/account_repository.dart';
import '../repositories/avatar_storage_service.dart';
import '../repositories/commerce_repository.dart';
import '../repositories/device_repository.dart';
import '../repositories/game_repository.dart';
import '../repositories/player_repository.dart';
import '../repositories/rating_repository.dart';
import '../repositories/social_repository.dart';
import 'engine_call.dart';
import 'game_socket.dart';

/// A configured EigenInteractive backend.
///
/// The caller owns [http], including authentication, retry, timeouts, and
/// lifecycle. This runtime owns the generated HTTP resources and socket-ticket
/// exchange so presentation packages never need to depend on generated API
/// classes.
class EigenClient {
  /// Set the engine origin on Dio before constructing the client.
  EigenClient({required Dio http})
    : games = GameRepository(http, _socket(http)),
      social = SocialRepository(http),
      account = AccountRepository(http),
      commerce = CommerceRepository(http),
      avatar = AvatarStorageService(http),
      devices = DeviceRepository(http),
      ratings = RatingRepository(http),
      players = PlayerRepository(http);

  static GameSocket _socket(Dio http) {
    final games = GamesApi(http);
    return GameSocket(
      baseUrl: http.options.baseUrl,
      ticketProvider: (gameId) async {
        final response = await engineData(
          () => games.createSocketTicket(gameId: gameId),
        );
        return response.ticket;
      },
    );
  }

  /// Discovery, lifecycle commands, play, replay, and live sessions.
  final GameRepository games;

  /// Friends, requests, blocks, user search, and friends' games.
  final SocialRepository social;

  /// The authenticated account's sync, profile, and lifecycle.
  final AccountRepository account;

  /// Catalog, purchases and access for the authenticated account.
  final CommerceRepository commerce;

  /// The authenticated user's avatar upload endpoint.
  final AvatarStorageService avatar;

  /// Push registrations for the authenticated user's installations.
  final DeviceRepository devices;

  /// Other players' ratings.
  final RatingRepository ratings;

  /// Batched public player identity reads.
  final PlayerRepository players;
}
