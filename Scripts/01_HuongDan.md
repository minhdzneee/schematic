# Bước 01 · Tạo và kiểm tra thư viện Gimbal

Chạy **CreateSymbols** một lần trong Altium Designer. Bước này tạo thư viện ký hiệu và báo cáo chân. Bước 02 mới tạo sáu trang sơ đồ, bước 03 đặt linh kiện và bước 04 đi dây, đặt No-ERC.

## Chạy trong Altium

1. Trên máy Windows có Altium, giữ nguyên cấu trúc thư mục dưới đây. Nếu đã mở project script từ bước 00, đóng rồi mở lại để Altium nhận file mới. Không cần chạy lại bước 00.
2. Mở `Scripts\Gimbal_Schematic_Automation.PrjScr` bằng **File → Open**.
3. Chọn **File → Run Script… → 01_CreateSymbols.pas → CreateSymbols**. Nếu Altium yêu cầu chọn báo cáo, chọn `00_LibReport.tsv` gốc trong thư mục dự án. Tránh lưu lại TSV qua Excel vì số chân có thể bị đổi định dạng.
4. Đợi hộp thoại **Step 01**. Script lần lượt mở các thư viện nguồn để đọc ký hiệu, sau đó lưu, mở lại và kiểm tra thư viện đích. Giữ nguyên các cửa sổ cho đến khi có kết quả.

```text
Draw_Schematic\
  00_LibReport.tsv
  Libraries\Altium-Libraly\     (19 file SchLib gốc)
  Scripts\Gimbal_Schematic_Automation.PrjScr
  Scripts\00_InspectSchLib.pas
  Scripts\01_CreateSymbols.pas
```

Sau khi chạy thành công, hai file nằm cạnh `00_LibReport.tsv`.

- `Gimbal_Project.SchLib` chứa các ký hiệu dùng cho dự án.
- `01_SymbolReport.tsv` ghi số và tên chân, phần của linh kiện, tọa độ đầu nối điện tính bằng mil và trạng thái lưới. Cột `WiringIntent` ghi kết nối **dự kiến** của U1 và J1.

Dòng cuối dự kiến cho đúng bộ thư viện đã quét ở bước 00 là

```text
OK   Symbols=1095   Pins=3499   OFF_GRID=0   Errors=0   Redrawn=101   Reopened=YES
```

Đây là mốc đối chiếu của phép thử mô phỏng. Chỉ file TSV do Altium tạo mới cho biết kết quả thực tế. Báo cáo bước 01 chưa kiểm tra ERC.

## Kiểm tra bằng mắt

Mở bảng **SCH Library** khi `Gimbal_Project.SchLib` đang hoạt động. Tìm theo cột thứ nhất và dùng **View → Fit All Objects** hoặc phóng to để đọc chân. Bật lưới 100 mil và kiểm tra đầu tự do của chân trên giao điểm lưới. Dùng [bản đối chiếu bốn trang](../output/pdf/01_KiemTraChan.pdf) để kiểm tra số và tên chân. Màu và khoảng cách trong PDF được điều chỉnh để dễ đọc.

| Tìm theo LibReference | Điểm cần kiểm tra |
| --- | --- |
| `TPS26631PWPR` | U1 có 20 chân và EP 21. GND 9, MODE 12, SHDN 13, FLT 15, PGOOD 17, OUT 18–20. Để hở 12 và 13, đặt No-ERC ở bước 04. |
| `AMASS XT30PW Right Angle` | J1 có chân 1 `GND-` về PGND và chân 2 `VCC+` về VIN_RAW. |
| `CSD19537Q3`, `BSS138`, `SMBJ26A` | Q1 có S 1–3, G 4 và D 5–8. Q2 có G 1, S 2 và D 3. D1 có A 1 và K 2. |
| `STM32G474VET6` | U5 có 100 chân, không có VCAP. Xem nhóm dao động 12–13, NRST 14, BOOT0 95 và các chân nguồn. |
| `DRV8316CTRGFR` | U6–U8 dùng chung symbol 40 chân và EP 41. Chú ý 3, 4, 5, 24, 25, 33, 34, 36 và 38–40. |
| `ICM-42688-P`, `AS5047P-ATSM` | U9 có RESV 7 và CLKIN/FSYNC 9. U10–U12 có TEST 5, VDD 11 và VDD3V3 12. |
| `USB Type-C 16P USB2.0 SMD` | J6 có 16 tiếp điểm và S1 SHIELD. Kiểm tra cả hai hàng A và B. |

## Dữ liệu đã dùng

- Báo cáo gốc có 19 thư viện, 1.886 symbol, 12.399 chân và 5.487 đầu chân lệch lưới. Script chỉ đọc thư viện gốc.
- Trong 1.082 symbol cơ bản cần chuẩn hóa, 981 symbol cho phép dịch nguyên hình. Với 101 symbol có khoảng cách chân không đều theo lưới, script vẽ lại khung và sắp chân theo từng phần. Hình dáng của nhóm này có thể khác bản gốc. Script đối chiếu lại từng phần, số chân, tên chân, vị trí, điểm trùng và lưới 100 mil.
- Thêm 12 symbol chuyên dụng và J1 thành 1.095 symbol. Hai symbol `BSS138` và `SMBJ26A` được tạo từ `FET BSS138` và `TVS SMBJ Unidirectional`. Script không nhập hàng loạt các IC hoặc module ngoài danh sách thiết kế.
- Theo lựa chọn đã xác nhận, U1 dùng **TPS26631PWPR** và MODE để hở để khóa lỗi. Áp dụng sơ đồ chân PWP trong [tài liệu TI SLVSE94G, hình 5-2 và bảng 5-1](https://www.ti.com/lit/ds/symlink/tps2663.pdf#page=3) cùng [bảng 8-1](https://www.ti.com/lit/ds/symlink/tps2663.pdf#page=28). Không dùng bảng chân U1 cũ để đi dây. J1 theo cực tính trong thư viện XT30PW. Các file đặc tả và BOM gốc được giữ nguyên.

## Gửi lại trước bước 02

Gửi file **`01_SymbolReport.tsv`** gốc cùng ảnh chụp U1 và U5 trong **SCH Library**. Nếu một symbol hiển thị bất thường, gửi thêm ảnh có tên symbol và vị trí chân.

Nếu xuất hiện **Step 01 stopped**, gửi báo cáo lỗi và ảnh hộp thoại. Nếu lỗi biên dịch xảy ra trước khi có báo cáo, gửi ảnh có dòng lệnh được đánh dấu và phiên bản trong **Help → About**. Không dùng thư viện tạo dở. Script từ chối ghi đè `Gimbal_Project.SchLib`. Khi cần chạy lại, đóng thư viện đích và chuyển bản cũ sang thư mục sao lưu trước.
