# AGENTS.md

Hồ sơ dự án cho agent. Repo là fork `termux-packages` của `xWizkMts/wizk-packages`, dùng để build và publish gói Termux/WizkTerm lên APT repo riêng.

## Tổng quan

- Stack: Bash, Docker builder (`ghcr.io/termux/package-builder`), Android NDK r30 (`TERMUX_NDK_VERSION_NUM=30` trong `scripts/properties.sh`), GitHub Actions.
- Không có version chung cho dự án; version từng gói nằm ở `TERMUX_PKG_VERSION` trong `<repo>/<pkg>/build.sh`.
- Nhánh chính: `master`. Repo: `https://github.com/xWizkMts/wizk-packages`.
- Ba APT repo: `wizkterm-main`, `wizkterm-root`, `wizkterm-x11` (khai báo trong `repo.json`), publish lên Cloudflare R2 và phục vụ tại `https://wizk-repos.chuong.qzz.io/...`.

## Cấu trúc thư mục

- `packages/`, `x11-packages/`, `root-packages/`: recipe gói (mỗi gói một thư mục gồm `build.sh` + patch/subpackage).
- `disabled-packages/`: recipe đang tắt, không build mặc định.
- `scripts/build/`: các bước build (`termux_step_*`), massage package, tạo `.deb`.
- `scripts/updates/`, `scripts/bin/update-packages`: bot auto-update, tạo issue khi build fail.
- `scripts/utils/`: kiểm tra conflict file, audit/report package, reuse artifact PR.
- `scripts/publish-repo.sh`, `scripts/verify-apt-repo.sh`, `scripts/migrate-gitlab-to-r2.sh`: publish/verify/migrate R2.
- `.github/workflows/`: `packages.yml` (build + upload), `package_updates.yml` (bot 6h/lần), `lint_pr.yml`, `check_repository_health.yml`, `migrate-r2.yml`, ...
- `apt-keys/wizkterm.gpg`: khoá công khai APT; `repo.json`: cấu hình repo; `site/`: asset tĩnh.

## Luồng chính

- Build: `build-package.sh` gọi lần lượt các script `scripts/build/termux_step_*.sh`, tạo `.deb` trong `output/`.
- Auto-update: `scripts/bin/update-packages` -> `termux_pkg_upgrade_version` (sửa version/checksum trong `build.sh`) -> build trong Docker -> `_termux_check_new_debs_for_conflicts` -> commit/push `bump(...)`; lỗi thì mở issue "Auto update failing for <pkg>".
- Conflict check quét mọi `.deb` mới trong `output/` (gồm cả dependency vừa build lại), đối chiếu `Packages`/`Contents` trên R2; file trùng với gói đã publish mà không khai báo `Conflicts`/`Replaces`/`Breaks` thì fail.
- Publish: job `upload` của `packages.yml` chỉ chạy trên `master`, gọi `scripts/publish-repo.sh` (rclone sync R2, sinh metadata, ký GPG, verify).

## Lệnh chính

- Lint recipe (đã chạy): `bash scripts/lint-packages.sh packages/<pkg>/build.sh`
  - Env Android của app có thể fail EOL do `xxd -s -2` không hỗ trợ; kiểm tra tay bằng `tail -c 2 packages/<pkg>/build.sh | xxd`.
- Build trong Docker (chưa kiểm chứng, môi trường AntiGem không có Docker): `./scripts/run-docker.sh ./build-package.sh -a aarch64 <pkg>`
- Build on-device (chưa kiểm chứng): `./build-package.sh -a aarch64 <pkg>`
- Build all / clean (chưa kiểm chứng): `./build-all.sh`, `./clean.sh`
- Cập nhật checksum (chưa kiểm chứng): `scripts/bin/update-checksum <pkg>`
- Kiểm tra conflict file trước publish (chưa kiểm chứng): `scripts/utils/termux_check_file_conflicts.sh <thư-mục-deb>`
- Publish tay (chưa kiểm chứng, xem README): `./scripts/publish-repo.sh --debs <dir> --work <dir>` (thêm `--dry-run` để không đụng bucket).
- Không có test suite local; kiểm chứng bằng lint, `bash -n`, `patch --dry-run`, `sha256sum`, mô phỏng bước massage, và CI `packages.yml`/`lint_pr.yml`.
- Trong env AntiGem không có `/usr/bin/env`; chạy script bằng `bash scripts/...` thay vì `./scripts/...`.

## Convention

- Recipe gói dùng biến `TERMUX_PKG_*`, đặt theo thứ tự/style của các gói lân cận; patch là unified diff đặt cạnh `build.sh`.
- Comment tiếng Việt đầy đủ dấu; log/prefix commit theo phong cách hiện có trong repo.
- `packages/`, `x11-packages/`, `root-packages/` mỗi gói một thư mục; subpackage dùng `*.subpackage.sh`.
- Commit format `<prefix>(<scope>): <mô tả ngắn thể mệnh lệnh>`; prefix: `feat|fix|style|refactor|perf|test|docs|ci|chore`; stage đúng file của task, xem `git diff --staged` trước commit.
- Task mới tạo nhánh từ `origin/master` (`fix/...`, `feat/...`); không push/merge/rebase khi chưa được yêu cầu.
- Báo cáo cuối theo mẫu chung (Trạng thái DONE/PARTIAL/BLOCKED, đã thay đổi, lỗi phát hiện, kiểm chứng, rủi ro, commit).
- Đổi lệnh/cấu trúc/convention thì cập nhật `README.md`, `AGENTS.md`, `CLAUDE.md` trong cùng task.

## Kiểm chứng / test

- Sửa patch: tải source đúng version, chạy `patch -p1 --dry-run < <file>.patch` cho từng patch (đã dùng cho btrfs-progs 7.3).
- Bump version: tải tarball từ `TERMUX_PKG_SRCURL`, đối chiếu `sha256sum` với `TERMUX_PKG_SHA256`, kiểm tra `patch --dry-run`.
- Sửa `TERMUX_PKG_RM_AFTER_INSTALL`: chú ý thứ tự massage (nén man page trước khi xoá); có thể mô phỏng gzip rồi `rm -Rf` danh sách để kiểm tra file còn sót.
- CI build gói thay đổi bằng `packages.yml`; lint PR bằng `lint_pr.yml`; không tự bỏ qua/tắt check.

## Git

- Trước khi sửa: `git status`, ghi commit gốc; baseline lint/build nếu làm được.
- Chia thay đổi theo phần logic; mỗi phần verify xong commit ngay.
- Không commit `output/`, `debs/`, tarball tải về, `.termux-build`, file generated, secrets.
- Không commit thẳng lên `master`; task nhỏ (typo/docs/1 dòng) được bỏ plan/branch nhưng vẫn self-review + verify.

## Vùng cấm

- Không commit secret/credential (R2 keys, GPG private key/passphrase, token); không hardcode đường dẫn mật khẩu.
- Không sửa/xoá migration, workflow, script publish ngoài scope task; không đổi `.github/workflows/*` khi chưa được yêu cầu.
- Không xoá/skip/nới test, lint, typecheck hay dùng `--no-verify` để cho pass.
- Không publish/upload/ghi dữ liệu lên R2 hoặc chạy migrate khi chưa được duyệt.

## Bẫy thường gặp

- `termux_step_massage.sh` nén man page thành `.gz` **trước** khi chạy `TERMUX_PKG_RM_AFTER_INSTALL`: danh sách xoá phải ghi đường dẫn `.gz`.
- Builder tự build lại dependency nếu không tải được từ repo; conflict check quét cả `.deb` của dependency, nên lỗi conflict có thể nằm ở dependency chứ không phải gói đang update (ví dụ `e2fsprogs` ship `compile_et.1.gz` đụng `krb5`).
- Issue "Auto update failing" bị GitHub cắt ở 65.536 ký tự; lấy log đầy đủ bằng `gh run view <run> --job <job> --log` rồi grep quanh gói lỗi.
- `termux_setup_rust.sh`/`build-package.sh` dùng đường dẫn cố định `/data/data/com.wizkterm/...`; trong môi trường AntiGem (`/data/user/0/ai.antigem/...`) không chạy trực tiếp được.
- Android toybox `xxd` không hỗ trợ `xxd -s -2`; shebang `/usr/bin/env` không có trong env AntiGem.

## Giao tiếp

- Tiếng Việt, ngắn gọn, đi thẳng vào việc.
- Chat pha chút vibe Gen Z cho đỡ khô: thỉnh thoảng một từ lóng hoặc emoji ("ok la", "xịn xò", "toang nhẹ", "fix xong rồi nè 🫡"). Một tí thôi, tối đa 1–2 chỗ mỗi tin.
- `README.md` được pha nhẹ ở lời giới thiệu; phần cài đặt và lệnh giữ rõ ràng.
- Tắt vibe trong code, comment, commit, `AGENTS.md`, `CLAUDE.md`, báo cáo; khi cảnh báo an toàn, xin xác nhận lệnh nguy hiểm, hoặc khi user đang gấp hay bực.
- Vui mấy thì vui: lỗi vẫn gọi là lỗi, số liệu vẫn phải chính xác.
