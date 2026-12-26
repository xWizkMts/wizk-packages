@AGENTS.md

## Riêng cho Claude

- Phải trình plan và chờ duyệt trước khi sửa: schema/API public, kiến trúc, thay đổi nhiều module/package, `.github/workflows/*`, `scripts/publish-repo.sh`, `scripts/verify-apt-repo.sh`, migrate R2/GitLab, đổi convention dùng chung.
- Kiến trúc/build/publish/CI và convention chi tiết: xem `AGENTS.md` (import ở trên).
- Port debug: chỉ dùng port riêng, không chiếm port của service đang chạy.
- Server/API/repo đang chạy sẵn: không dừng, restart, chiếm port; debug trên instance/port riêng. Instance debug dùng chung DB/R2 → hỏi trước khi ghi dữ liệu.
- Lệnh cần hỏi trước: publish (`scripts/publish-repo.sh`), migrate R2, upload/ghi/xoá dữ liệu trên R2, thao tác GPG key/secret, push/merge/rebase/force push, xoá file hoặc thay đổi không phải của mình, chạy Docker ảnh hưởng container đang chạy sẵn.
