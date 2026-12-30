# eigen_api.api.GamesApi

## Load the API package
```dart
import 'package:eigen_api/api.dart';
```

All URIs are relative to *http://localhost*

Method | HTTP request | Description
------------- | ------------- | -------------
[**addBot**](GamesApi.md#addbot) | **POST** /api/engine/games/{gameId}/add-bot | 
[**appendLocalTransitions**](GamesApi.md#appendlocaltransitions) | **POST** /api/engine/games/{gameId}/local/transitions | 
[**cancelGame**](GamesApi.md#cancelgame) | **POST** /api/engine/games/{gameId}/cancel | 
[**createGame**](GamesApi.md#creategame) | **POST** /api/engine/games | 
[**createLocalGame**](GamesApi.md#createlocalgame) | **POST** /api/engine/games/local | 
[**createSocketTicket**](GamesApi.md#createsocketticket) | **POST** /api/engine/games/{gameId}/socket-ticket | 
[**createSoloGame**](GamesApi.md#createsologame) | **POST** /api/engine/games/solo | 
[**forfeitGame**](GamesApi.md#forfeitgame) | **POST** /api/engine/games/{gameId}/forfeit | 
[**getFrames**](GamesApi.md#getframes) | **GET** /api/engine/games/{gameId}/frames | 
[**getGame**](GamesApi.md#getgame) | **GET** /api/engine/games/{gameId} | 
[**getGameSession**](GamesApi.md#getgamesession) | **GET** /api/engine/games/{gameId}/session | 
[**getLobby**](GamesApi.md#getlobby) | **GET** /api/engine/lobby | 
[**getLocalRecord**](GamesApi.md#getlocalrecord) | **GET** /api/engine/games/{gameId}/local | 
[**joinGame**](GamesApi.md#joingame) | **POST** /api/engine/games/{gameId}/join | 
[**joinGameByCode**](GamesApi.md#joingamebycode) | **POST** /api/engine/games/join-by-code | 
[**leaveGame**](GamesApi.md#leavegame) | **POST** /api/engine/games/{gameId}/leave | 
[**startGame**](GamesApi.md#startgame) | **POST** /api/engine/games/{gameId}/start | 
[**submitAction**](GamesApi.md#submitaction) | **POST** /api/engine/games/{gameId}/action | 


# **addBot**
> CommandAccepted addBot(gameId, addBot)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final AddBot addBot = ; // AddBot | 

try {
    final response = api.addBot(gameId, addBot);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->addBot: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **addBot** | [**AddBot**](AddBot.md)|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **appendLocalTransitions**
> LocalTransitionsApplied appendLocalTransitions(gameId, localTransitions)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final LocalTransitions localTransitions = ; // LocalTransitions | 

try {
    final response = api.appendLocalTransitions(gameId, localTransitions);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->appendLocalTransitions: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **localTransitions** | [**LocalTransitions**](LocalTransitions.md)|  | 

### Return type

[**LocalTransitionsApplied**](LocalTransitionsApplied.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **cancelGame**
> CommandAccepted cancelGame(gameId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 

try {
    final response = api.cancelGame(gameId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->cancelGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createGame**
> Created createGame(createGame)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final CreateGame createGame = ; // CreateGame | 

try {
    final response = api.createGame(createGame);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->createGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **createGame** | [**CreateGame**](CreateGame.md)|  | 

### Return type

[**Created**](Created.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createLocalGame**
> LocalStarted createLocalGame(createLocalGame)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final CreateLocalGame createLocalGame = ; // CreateLocalGame | 

try {
    final response = api.createLocalGame(createLocalGame);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->createLocalGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **createLocalGame** | [**CreateLocalGame**](CreateLocalGame.md)|  | 

### Return type

[**LocalStarted**](LocalStarted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createSocketTicket**
> SocketTicket createSocketTicket(gameId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 

try {
    final response = api.createSocketTicket(gameId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->createSocketTicket: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 

### Return type

[**SocketTicket**](SocketTicket.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **createSoloGame**
> SoloStarted createSoloGame(createSolo)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final CreateSolo createSolo = ; // CreateSolo | 

try {
    final response = api.createSoloGame(createSolo);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->createSoloGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **createSolo** | [**CreateSolo**](CreateSolo.md)|  | 

### Return type

[**SoloStarted**](SoloStarted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **forfeitGame**
> CommandAccepted forfeitGame(gameId, forfeit)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final Forfeit forfeit = ; // Forfeit | 

try {
    final response = api.forfeitGame(gameId, forfeit);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->forfeitGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **forfeit** | [**Forfeit**](Forfeit.md)|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getFrames**
> Frames getFrames(gameId, from, to)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final int from = 56; // int | 
final int to = 56; // int | 

try {
    final response = api.getFrames(gameId, from, to);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->getFrames: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **from** | **int**|  | [optional] [default to 0]
 **to** | **int**|  | [optional] 

### Return type

[**Frames**](Frames.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getGame**
> GameSummary getGame(gameId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 

try {
    final response = api.getGame(gameId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->getGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 

### Return type

[**GameSummary**](GameSummary.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getGameSession**
> Session getGameSession(gameId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 

try {
    final response = api.getGameSession(gameId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->getGameSession: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 

### Return type

[**Session**](Session.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getLobby**
> Lobby getLobby(limit, cursor)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final int limit = 56; // int | 
final String cursor = cursor_example; // String | 

try {
    final response = api.getLobby(limit, cursor);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->getLobby: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **limit** | **int**|  | [optional] [default to 20]
 **cursor** | **String**|  | [optional] 

### Return type

[**Lobby**](Lobby.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getLocalRecord**
> LocalRecord getLocalRecord(gameId, from, to)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final int from = 56; // int | 
final int to = 56; // int | 

try {
    final response = api.getLocalRecord(gameId, from, to);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->getLocalRecord: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **from** | **int**|  | [optional] [default to 0]
 **to** | **int**|  | [optional] 

### Return type

[**LocalRecord**](LocalRecord.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **joinGame**
> CommandAccepted joinGame(gameId, join)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final Join join = ; // Join | 

try {
    final response = api.joinGame(gameId, join);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->joinGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **join** | [**Join**](Join.md)|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **joinGameByCode**
> CommandAccepted joinGameByCode(joinByCode)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final JoinByCode joinByCode = ; // JoinByCode | 

try {
    final response = api.joinGameByCode(joinByCode);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->joinGameByCode: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **joinByCode** | [**JoinByCode**](JoinByCode.md)|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **leaveGame**
> CommandAccepted leaveGame(gameId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 

try {
    final response = api.leaveGame(gameId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->leaveGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **startGame**
> CommandAccepted startGame(gameId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 

try {
    final response = api.startGame(gameId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->startGame: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **submitAction**
> CommandAccepted submitAction(gameId, action)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getGamesApi();
final String gameId = gameId_example; // String | 
final Action action = ; // Action | 

try {
    final response = api.submitAction(gameId, action);
    print(response);
} catch on DioException (e) {
    print('Exception when calling GamesApi->submitAction: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **gameId** | **String**|  | 
 **action** | [**Action**](Action.md)|  | 

### Return type

[**CommandAccepted**](CommandAccepted.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: application/json
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

