# eigen_api.api.PlayersApi

## Load the API package
```dart
import 'package:eigen_api/api.dart';
```

All URIs are relative to *http://localhost*

Method | HTTP request | Description
------------- | ------------- | -------------
[**getPlayerGames**](PlayersApi.md#getplayergames) | **GET** /api/engine/players/{playerId}/games | 
[**getPlayerRatings**](PlayersApi.md#getplayerratings) | **GET** /api/engine/players/{playerId}/ratings | 
[**getPlayers**](PlayersApi.md#getplayers) | **GET** /api/engine/players | 


# **getPlayerGames**
> PlayerGames getPlayerGames(playerId, limit, cursor)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getPlayersApi();
final String playerId = playerId_example; // String | 
final int limit = 56; // int | 
final String cursor = cursor_example; // String | 

try {
    final response = api.getPlayerGames(playerId, limit, cursor);
    print(response);
} catch on DioException (e) {
    print('Exception when calling PlayersApi->getPlayerGames: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **playerId** | **String**|  | 
 **limit** | **int**|  | [optional] [default to 20]
 **cursor** | **String**|  | [optional] 

### Return type

[**PlayerGames**](PlayerGames.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getPlayerRatings**
> Ratings getPlayerRatings(playerId)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getPlayersApi();
final String playerId = playerId_example; // String | 

try {
    final response = api.getPlayerRatings(playerId);
    print(response);
} catch on DioException (e) {
    print('Exception when calling PlayersApi->getPlayerRatings: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **playerId** | **String**|  | 

### Return type

[**Ratings**](Ratings.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

# **getPlayers**
> Players getPlayers(ids)



### Example
```dart
import 'package:eigen_api/api.dart';
// TODO Configure API key authorization: browser
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKey = 'YOUR_API_KEY';
// uncomment below to setup prefix (e.g. Bearer) for API key, if needed
//defaultApiClient.getAuthentication<ApiKeyAuth>('browser').apiKeyPrefix = 'Bearer';

final api = EigenApi().getPlayersApi();
final String ids = ids_example; // String | 

try {
    final response = api.getPlayers(ids);
    print(response);
} catch on DioException (e) {
    print('Exception when calling PlayersApi->getPlayers: $e\n');
}
```

### Parameters

Name | Type | Description  | Notes
------------- | ------------- | ------------- | -------------
 **ids** | **String**|  | 

### Return type

[**Players**](Players.md)

### Authorization

[session](../README.md#session), [browser](../README.md#browser)

### HTTP request headers

 - **Content-Type**: Not defined
 - **Accept**: application/json

[[Back to top]](#) [[Back to API list]](../README.md#documentation-for-api-endpoints) [[Back to Model list]](../README.md#documentation-for-models) [[Back to README]](../README.md)

