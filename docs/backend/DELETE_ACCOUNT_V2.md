API update (live now):
1. Delete account
- Old: DELETE /api/v1/account. It now returns 404.
- New: POST /api/v1/account/delete
- Send password and reason in the request body, not in the URL. If the password is in the URL, the request fails with 422.
- reason is still optional. The limit is now 500 characters (it was 24), so please update the counter on the delete screen.
2. Image limit
- A post can have max 10 images. A comment can also have max 10.
- When you edit a post or comment, the images it already has count toward the 10. Example: a post with 8 images can take only 2 more.
- Over the limit, the API returns 422 with an error on media_ids.
