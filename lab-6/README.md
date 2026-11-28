# Lab 6: Build a Network-Driven Directory

- **Endpoint:** `https://jsonplaceholder.typicode.com/users`
- **Architecture:** Networking is separated into `DirectoryServiceProtocol` and `PublicDirectoryService`, while `NetworkDirectoryViewModel` drives `loading`, `loaded`, and `failure` states.

## Test Cases (5+)
1. **Success Load:** Valid network response returns 10 users; list renders names and company/username subtitles, and tapping a row opens `MemberProfileDetailView`.
2. **Invalid URL Handling:** Malformed endpoint URL throws `DirectoryFetchError.invalidEndpoint` and shows an error message with a `Retry` button.
3. **Non-Success HTTP Status:** Status codes such as `404` or `500` throw `DirectoryFetchError.badStatus` and display an error state without hard-coded fallback records.
4. **Decoding Failure:** Corrupt or mismatched JSON throws `DirectoryFetchError.decodingFailed` and surfaces a clear error state.
5. **Empty / No-Match Results & Offline/Network Failure:** An unmatched search filter throws `DirectoryFetchError.emptyDirectory`, and airplane mode / unreachable host throws `DirectoryFetchError.transportFailure` with `Retry` recovery.

## Extension Note: Avoiding Excessive Requests
`scheduleDebouncedSearch()` cancels any in-flight `Task` and waits `350 ms` before firing a new fetch, preventing a request on every keystroke while typing quickly.
