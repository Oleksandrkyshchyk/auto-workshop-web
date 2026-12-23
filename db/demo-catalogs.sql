-- До імпорту зупиніть запис із застосунку та перевірте свіжу повну резервну копію
-- auto_workshop_web поза Git. Запускайте файл цілком в окремому з'єднанні без --force.
-- У разі помилки до завершення скрипту виконайте ROLLBACK або закрийте з'єднання.
USE auto_workshop_web;
SET NAMES utf8mb4 COLLATE utf8mb4_0900_ai_ci;

START TRANSACTION;

-- Повторний запуск або інший початковий склад довідників не має додавати рядків.
SET @ready = (
    (SELECT COUNT(*) = 4 AND SUM((SupplierID, Name) IN (
        (1, 'АвтоКомплект'), (2, 'МоторДеталь'), (3, 'АвтоРесурс'), (4, 'АвтоТест Сервіс')
    )) = 4 FROM auto_workshop_web.supplier)
    AND (SELECT COUNT(*) = 9 AND MIN(WorkTypeID) = 1 AND MAX(WorkTypeID) = 9
         FROM auto_workshop_web.worktype)
    AND (SELECT COUNT(*) = 11 AND MIN(SparePartID) = 1 AND MAX(SparePartID) = 11
         FROM auto_workshop_web.sparepart)
);

SELECT DATABASE() AS target_schema, @ready AS initial_state_ok;

INSERT INTO auto_workshop_web.supplier (SupplierID, Name, Phone)
SELECT v.SupplierID, v.Name, v.Phone
FROM (VALUES
    ROW(5, 'Фільтр Сервіс Суми', '+380000000105'),
    ROW(6, 'OilWay Sumy', '+380000000106'),
    ROW(7, 'Диск і Колодка', '+380000000107'),
    ROW(8, 'Ходова Плюс', '+380000000108'),
    ROW(9, 'SparkLine Auto', '+380000000109'),
    ROW(10, 'Ремінь-Сервіс', '+380000000110')
) AS v(SupplierID, Name, Phone)
WHERE @ready;
SET @added_suppliers = ROW_COUNT();

INSERT INTO auto_workshop_web.worktype (WorkTypeID, Name, BasePrice, StandardDuration)
SELECT v.WorkTypeID, v.Name, v.BasePrice, v.StandardDuration
FROM (VALUES
    ROW(10, 'Діагностика гальмівної системи', 400.00, 0.75),
    ROW(11, 'Перевірка герметичності системи охолодження', 450.00, 0.75),
    ROW(12, 'Вимірювання компресії в циліндрах двигуна', 700.00, 1.25),
    ROW(13, 'Заміна паливного фільтра', 450.00, 0.75),
    ROW(14, 'Заміна гальмівної рідини з прокачуванням системи', 650.00, 1.00),
    ROW(15, 'Заміна охолоджувальної рідини', 600.00, 1.00),
    ROW(16, 'Заміна оливи в механічній коробці передач', 500.00, 0.75),
    ROW(17, 'Заміна ременя приводу допоміжних агрегатів', 550.00, 1.00),
    ROW(18, 'Заміна комплекту ременя ГРМ', 2700.00, 4.50),
    ROW(19, 'Заміна втулок стабілізатора (пара)', 600.00, 1.00),
    ROW(20, 'Заміна стійки стабілізатора', 350.00, 0.50),
    ROW(21, 'Заміна кульової опори', 650.00, 1.00),
    ROW(22, 'Заміна сайлентблоків переднього важеля', 950.00, 1.75),
    ROW(23, 'Заміна підшипника маточини', 1100.00, 2.00),
    ROW(24, 'Заміна наконечника рульової тяги', 450.00, 0.75),
    ROW(25, 'Обслуговування гальмівного супорта', 550.00, 1.00),
    ROW(26, 'Заміна гальмівного шланга з прокачуванням', 600.00, 1.00),
    ROW(27, 'Заміна котушки запалювання', 350.00, 0.50),
    ROW(28, 'Заміна прокладки клапанної кришки', 900.00, 1.50),
    ROW(29, 'Заміна термостата', 850.00, 1.50),
    ROW(30, 'Заміна водяного насоса', 1500.00, 2.50)
) AS v(WorkTypeID, Name, BasePrice, StandardDuration)
WHERE @ready AND @added_suppliers = 6;
SET @added_types = ROW_COUNT();

-- ID постачальника визначаємо за назвою незалежно від значення AUTO_INCREMENT.
INSERT INTO auto_workshop_web.sparepart (SparePartID, Name, SupplierID)
SELECT v.SparePartID, v.Name, s.SupplierID
FROM (VALUES
    -- Фільтри (34)
    ROW(79, 'Масляний фільтр для Daewoo Lanos 1.5', 'Фільтр Сервіс Суми'),
    ROW(80, 'Масляний фільтр для Chevrolet Lacetti 1.6', 'Фільтр Сервіс Суми'),
    ROW(81, 'Масляний фільтр для Renault Logan II 1.6', 'Фільтр Сервіс Суми'),
    ROW(82, 'Масляний фільтр для Skoda Octavia A5 1.6 MPI', 'Фільтр Сервіс Суми'),
    ROW(83, 'Масляний фільтр для Volkswagen Golf VI 1.6 TDI', 'Фільтр Сервіс Суми'),
    ROW(84, 'Масляний фільтр для Ford Focus II 1.6', 'Фільтр Сервіс Суми'),
    ROW(85, 'Масляний фільтр для Toyota Corolla E150 1.6', 'Фільтр Сервіс Суми'),
    ROW(86, 'Масляний фільтр для Mazda 3 BL 1.6', 'Фільтр Сервіс Суми'),
    ROW(30, 'Повітряний фільтр двигуна для Daewoo Lanos 1.5', 'МоторДеталь'),
    ROW(31, 'Повітряний фільтр двигуна для Chevrolet Lacetti 1.6', 'МоторДеталь'),
    ROW(32, 'Повітряний фільтр двигуна для Renault Logan II 1.6', 'МоторДеталь'),
    ROW(33, 'Повітряний фільтр двигуна для Skoda Octavia A5 1.6 MPI', 'МоторДеталь'),
    ROW(34, 'Повітряний фільтр двигуна для Volkswagen Golf VI 1.6 TDI', 'МоторДеталь'),
    ROW(35, 'Повітряний фільтр двигуна для Ford Focus II 1.6', 'МоторДеталь'),
    ROW(36, 'Повітряний фільтр двигуна для Hyundai Accent RB 1.4', 'МоторДеталь'),
    ROW(37, 'Повітряний фільтр двигуна для Mazda 3 BL 1.6', 'МоторДеталь'),
    ROW(87, 'Фільтр салону пиловий для Chevrolet Lacetti', 'Фільтр Сервіс Суми'),
    ROW(88, 'Фільтр салону пиловий для Renault Logan II', 'Фільтр Сервіс Суми'),
    ROW(89, 'Фільтр салону пиловий для Skoda Octavia A5', 'Фільтр Сервіс Суми'),
    ROW(90, 'Фільтр салону пиловий для Volkswagen Golf VI', 'Фільтр Сервіс Суми'),
    ROW(91, 'Фільтр салону пиловий для Ford Focus II', 'Фільтр Сервіс Суми'),
    ROW(92, 'Фільтр салону пиловий для Toyota Corolla E150', 'Фільтр Сервіс Суми'),
    ROW(93, 'Фільтр салону пиловий для Hyundai Accent RB', 'Фільтр Сервіс Суми'),
    ROW(94, 'Фільтр салону пиловий для Mazda 3 BL', 'Фільтр Сервіс Суми'),
    ROW(75, 'Вугільний фільтр салону для Skoda Octavia A5', 'АвтоТест Сервіс'),
    ROW(76, 'Вугільний фільтр салону для Ford Focus II', 'АвтоТест Сервіс'),
    ROW(77, 'Вугільний фільтр салону для Mazda 3 BL', 'АвтоТест Сервіс'),
    ROW(78, 'Вугільний фільтр салону для Opel Astra H', 'АвтоТест Сервіс'),
    ROW(95, 'Паливний фільтр для Daewoo Lanos 1.5', 'Фільтр Сервіс Суми'),
    ROW(96, 'Паливний фільтр для Chevrolet Lacetti 1.6', 'Фільтр Сервіс Суми'),
    ROW(97, 'Паливний фільтр для Renault Logan II 1.5 dCi', 'Фільтр Сервіс Суми'),
    ROW(98, 'Паливний фільтр для Volkswagen Golf VI 1.6 TDI', 'Фільтр Сервіс Суми'),
    ROW(99, 'Паливний фільтр для Skoda Octavia A5 1.9 TDI', 'Фільтр Сервіс Суми'),
    ROW(100, 'Паливний фільтр для Ford Focus II 1.6 TDCi', 'Фільтр Сервіс Суми'),

    -- Оливи й технічні рідини (15)
    ROW(101, 'Моторна олива 0W-20, 4 л', 'OilWay Sumy'),
    ROW(102, 'Моторна олива 0W-30, 4 л', 'OilWay Sumy'),
    ROW(103, 'Моторна олива 5W-40, 4 л', 'OilWay Sumy'),
    ROW(104, 'Моторна олива 10W-40, 4 л', 'OilWay Sumy'),
    ROW(105, 'Моторна олива 5W-30 ACEA C3, 5 л', 'OilWay Sumy'),
    ROW(106, 'Моторна олива 5W-30 ACEA A5/B5, 4 л', 'OilWay Sumy'),
    ROW(107, 'Трансмісійна олива 75W-80 GL-4, 1 л', 'OilWay Sumy'),
    ROW(108, 'Трансмісійна олива 75W-90 GL-4, 1 л', 'OilWay Sumy'),
    ROW(109, 'Рідина для АКПП ATF Dexron III, 1 л', 'OilWay Sumy'),
    ROW(110, 'Гальмівна рідина DOT 4, 1 л', 'OilWay Sumy'),
    ROW(111, 'Гальмівна рідина DOT 4 LV, 1 л', 'OilWay Sumy'),
    ROW(112, 'Антифриз G11, готова суміш, 5 л', 'OilWay Sumy'),
    ROW(113, 'Антифриз G12+, готова суміш, 5 л', 'OilWay Sumy'),
    ROW(114, 'Антифриз G12++, концентрат, 1,5 л', 'OilWay Sumy'),
    ROW(115, 'Дистильована вода, 5 л', 'OilWay Sumy'),

    -- Гальмівна система (32)
    ROW(116, 'Передні гальмівні колодки для Daewoo Lanos', 'Диск і Колодка'),
    ROW(117, 'Передні гальмівні колодки для Chevrolet Lacetti', 'Диск і Колодка'),
    ROW(118, 'Передні гальмівні колодки для Renault Logan II', 'Диск і Колодка'),
    ROW(119, 'Передні гальмівні колодки для Skoda Octavia A5', 'Диск і Колодка'),
    ROW(120, 'Передні гальмівні колодки для Volkswagen Golf VI', 'Диск і Колодка'),
    ROW(121, 'Передні гальмівні колодки для Ford Focus II', 'Диск і Колодка'),
    ROW(122, 'Передні гальмівні колодки для Toyota Corolla E150', 'Диск і Колодка'),
    ROW(123, 'Передні гальмівні колодки для Mazda 3 BL', 'Диск і Колодка'),
    ROW(12, 'Задні дискові гальмівні колодки для Chevrolet Lacetti', 'АвтоКомплект'),
    ROW(13, 'Задні дискові гальмівні колодки для Skoda Octavia A5', 'АвтоКомплект'),
    ROW(14, 'Задні дискові гальмівні колодки для Volkswagen Golf VI', 'АвтоКомплект'),
    ROW(15, 'Задні дискові гальмівні колодки для Ford Focus II', 'АвтоКомплект'),
    ROW(16, 'Задні дискові гальмівні колодки для Mazda 3 BL', 'АвтоКомплект'),
    ROW(17, 'Задні дискові гальмівні колодки для Opel Astra H', 'АвтоКомплект'),
    ROW(124, 'Передній гальмівний диск для Daewoo Lanos', 'Диск і Колодка'),
    ROW(125, 'Передній гальмівний диск для Chevrolet Lacetti', 'Диск і Колодка'),
    ROW(126, 'Передній гальмівний диск для Renault Logan II', 'Диск і Колодка'),
    ROW(127, 'Передній гальмівний диск для Skoda Octavia A5', 'Диск і Колодка'),
    ROW(128, 'Передній гальмівний диск для Volkswagen Golf VI', 'Диск і Колодка'),
    ROW(129, 'Передній гальмівний диск для Ford Focus II', 'Диск і Колодка'),
    ROW(130, 'Передній гальмівний диск для Toyota Corolla E150', 'Диск і Колодка'),
    ROW(131, 'Передній гальмівний диск для Mazda 3 BL', 'Диск і Колодка'),
    ROW(132, 'Задній гальмівний диск для Chevrolet Lacetti', 'Диск і Колодка'),
    ROW(133, 'Задній гальмівний диск для Skoda Octavia A5', 'Диск і Колодка'),
    ROW(134, 'Задній гальмівний диск для Volkswagen Golf VI', 'Диск і Колодка'),
    ROW(135, 'Задній гальмівний диск для Mazda 3 BL', 'Диск і Колодка'),
    ROW(18, 'Комплект напрямних переднього супорта для Chevrolet Lacetti', 'АвтоКомплект'),
    ROW(19, 'Комплект напрямних переднього супорта для Skoda Octavia A5', 'АвтоКомплект'),
    ROW(20, 'Комплект напрямних переднього супорта для Ford Focus II', 'АвтоКомплект'),
    ROW(21, 'Передній гальмівний шланг для Daewoo Lanos', 'АвтоКомплект'),
    ROW(22, 'Передній гальмівний шланг для Renault Logan II', 'АвтоКомплект'),
    ROW(23, 'Передній гальмівний шланг для Skoda Octavia A5', 'АвтоКомплект'),

    -- Підвіска, маточини та рульове керування (48)
    ROW(136, 'Передній сайлентблок переднього важеля для Daewoo Lanos', 'Ходова Плюс'),
    ROW(137, 'Передній сайлентблок переднього важеля для Chevrolet Lacetti', 'Ходова Плюс'),
    ROW(138, 'Передній сайлентблок переднього важеля для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(139, 'Передній сайлентблок переднього важеля для Ford Focus II', 'Ходова Плюс'),
    ROW(140, 'Задній сайлентблок переднього важеля для Daewoo Lanos', 'Ходова Плюс'),
    ROW(141, 'Задній сайлентблок переднього важеля для Chevrolet Lacetti', 'Ходова Плюс'),
    ROW(142, 'Задній сайлентблок переднього важеля для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(143, 'Задній сайлентблок переднього важеля для Ford Focus II', 'Ходова Плюс'),
    ROW(48, 'Сайлентблок задньої балки для Daewoo Lanos', 'АвтоРесурс'),
    ROW(49, 'Сайлентблок задньої балки для Renault Logan II', 'АвтоРесурс'),
    ROW(50, 'Сайлентблок задньої балки для Hyundai Accent RB', 'АвтоРесурс'),
    ROW(51, 'Сайлентблок задньої балки для Opel Astra H', 'АвтоРесурс'),
    ROW(52, 'Кульова опора переднього важеля для Daewoo Lanos', 'АвтоРесурс'),
    ROW(53, 'Кульова опора переднього важеля для Chevrolet Lacetti', 'АвтоРесурс'),
    ROW(54, 'Кульова опора переднього важеля для Renault Logan II', 'АвтоРесурс'),
    ROW(55, 'Кульова опора переднього важеля для Skoda Octavia A5', 'АвтоРесурс'),
    ROW(56, 'Кульова опора переднього важеля для Volkswagen Golf VI', 'АвтоРесурс'),
    ROW(57, 'Кульова опора переднього важеля для Ford Focus II', 'АвтоРесурс'),
    ROW(144, 'Стійка переднього стабілізатора для Chevrolet Lacetti', 'Ходова Плюс'),
    ROW(145, 'Стійка переднього стабілізатора для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(146, 'Стійка переднього стабілізатора для Volkswagen Golf VI', 'Ходова Плюс'),
    ROW(147, 'Стійка переднього стабілізатора для Ford Focus II', 'Ходова Плюс'),
    ROW(148, 'Стійка переднього стабілізатора для Toyota Corolla E150', 'Ходова Плюс'),
    ROW(149, 'Стійка переднього стабілізатора для Mazda 3 BL', 'Ходова Плюс'),
    ROW(150, 'Втулка переднього стабілізатора для Daewoo Lanos', 'Ходова Плюс'),
    ROW(151, 'Втулка переднього стабілізатора для Chevrolet Lacetti', 'Ходова Плюс'),
    ROW(152, 'Втулка переднього стабілізатора для Renault Logan II', 'Ходова Плюс'),
    ROW(153, 'Втулка переднього стабілізатора для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(154, 'Втулка переднього стабілізатора для Ford Focus II', 'Ходова Плюс'),
    ROW(155, 'Втулка переднього стабілізатора для Mazda 3 BL', 'Ходова Плюс'),
    ROW(24, 'Лівий наконечник рульової тяги для Renault Logan II', 'АвтоКомплект'),
    ROW(25, 'Лівий наконечник рульової тяги для Skoda Octavia A5', 'АвтоКомплект'),
    ROW(26, 'Лівий наконечник рульової тяги для Ford Focus II', 'АвтоКомплект'),
    ROW(27, 'Правий наконечник рульової тяги для Renault Logan II', 'АвтоКомплект'),
    ROW(28, 'Правий наконечник рульової тяги для Skoda Octavia A5', 'АвтоКомплект'),
    ROW(29, 'Правий наконечник рульової тяги для Ford Focus II', 'АвтоКомплект'),
    ROW(58, 'Підшипник передньої маточини для Daewoo Lanos', 'АвтоРесурс'),
    ROW(59, 'Підшипник передньої маточини для Chevrolet Lacetti', 'АвтоРесурс'),
    ROW(60, 'Підшипник передньої маточини для Renault Logan II', 'АвтоРесурс'),
    ROW(61, 'Підшипник передньої маточини для Toyota Corolla E150', 'АвтоРесурс'),
    ROW(62, 'Підшипник передньої маточини для Hyundai Accent RB', 'АвтоРесурс'),
    ROW(63, 'Підшипник передньої маточини для Mazda 3 BL', 'АвтоРесурс'),
    ROW(156, 'Лівий передній важіль підвіски для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(157, 'Лівий передній важіль підвіски для Ford Focus II', 'Ходова Плюс'),
    ROW(158, 'Лівий передній важіль підвіски для Mazda 3 BL', 'Ходова Плюс'),
    ROW(159, 'Правий передній важіль підвіски для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(160, 'Правий передній важіль підвіски для Ford Focus II', 'Ходова Плюс'),
    ROW(161, 'Правий передній важіль підвіски для Mazda 3 BL', 'Ходова Плюс'),

    -- Амортизатори та опори (20)
    ROW(64, 'Лівий передній амортизатор для Chevrolet Lacetti', 'АвтоРесурс'),
    ROW(65, 'Лівий передній амортизатор для Skoda Octavia A5', 'АвтоРесурс'),
    ROW(66, 'Лівий передній амортизатор для Ford Focus II', 'АвтоРесурс'),
    ROW(67, 'Лівий передній амортизатор для Mazda 3 BL', 'АвтоРесурс'),
    ROW(68, 'Правий передній амортизатор для Chevrolet Lacetti', 'АвтоРесурс'),
    ROW(69, 'Правий передній амортизатор для Skoda Octavia A5', 'АвтоРесурс'),
    ROW(70, 'Правий передній амортизатор для Ford Focus II', 'АвтоРесурс'),
    ROW(71, 'Правий передній амортизатор для Mazda 3 BL', 'АвтоРесурс'),
    ROW(162, 'Задній амортизатор для Daewoo Lanos', 'Ходова Плюс'),
    ROW(163, 'Задній амортизатор для Chevrolet Lacetti', 'Ходова Плюс'),
    ROW(164, 'Задній амортизатор для Renault Logan II', 'Ходова Плюс'),
    ROW(165, 'Задній амортизатор для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(166, 'Задній амортизатор для Ford Focus II', 'Ходова Плюс'),
    ROW(167, 'Задній амортизатор для Mazda 3 BL', 'Ходова Плюс'),
    ROW(72, 'Верхня опора переднього амортизатора для Renault Logan II', 'АвтоРесурс'),
    ROW(73, 'Верхня опора переднього амортизатора для Skoda Octavia A5', 'АвтоРесурс'),
    ROW(74, 'Верхня опора переднього амортизатора для Ford Focus II', 'АвтоРесурс'),
    ROW(168, 'Комплект пильовика та відбійника заднього амортизатора для Skoda Octavia A5', 'Ходова Плюс'),
    ROW(169, 'Комплект пильовика та відбійника заднього амортизатора для Ford Focus II', 'Ходова Плюс'),
    ROW(170, 'Комплект пильовика та відбійника заднього амортизатора для Mazda 3 BL', 'Ходова Плюс'),

    -- Система запалювання (17)
    ROW(171, 'Свічка запалювання для Daewoo Lanos 1.5', 'SparkLine Auto'),
    ROW(172, 'Свічка запалювання для Chevrolet Lacetti 1.6', 'SparkLine Auto'),
    ROW(173, 'Свічка запалювання для Renault Logan II 1.6', 'SparkLine Auto'),
    ROW(174, 'Свічка запалювання для Skoda Octavia A5 1.6 MPI', 'SparkLine Auto'),
    ROW(175, 'Свічка запалювання для Ford Focus II 1.6', 'SparkLine Auto'),
    ROW(176, 'Свічка запалювання для Toyota Corolla E150 1.6', 'SparkLine Auto'),
    ROW(177, 'Свічка запалювання для Hyundai Accent RB 1.4', 'SparkLine Auto'),
    ROW(178, 'Свічка запалювання для Mazda 3 BL 1.6', 'SparkLine Auto'),
    ROW(179, 'Котушка запалювання для Renault Logan II 1.6', 'SparkLine Auto'),
    ROW(180, 'Котушка запалювання для Skoda Octavia A5 1.6 MPI', 'SparkLine Auto'),
    ROW(181, 'Котушка запалювання для Ford Focus II 1.6', 'SparkLine Auto'),
    ROW(182, 'Котушка запалювання для Toyota Corolla E150 1.6', 'SparkLine Auto'),
    ROW(183, 'Котушка запалювання для Hyundai Accent RB 1.4', 'SparkLine Auto'),
    ROW(184, 'Котушка запалювання для Mazda 3 BL 1.6', 'SparkLine Auto'),
    ROW(185, 'Комплект високовольтних проводів для Daewoo Lanos 1.5', 'SparkLine Auto'),
    ROW(186, 'Комплект високовольтних проводів для Chevrolet Lacetti 1.6', 'SparkLine Auto'),
    ROW(187, 'Комплект високовольтних проводів для Skoda Octavia A5 1.6 MPI', 'SparkLine Auto'),

    -- Двигун, приводні ремені й охолодження (23)
    ROW(188, 'Комплект ременя ГРМ з роликами для Daewoo Lanos 1.5', 'Ремінь-Сервіс'),
    ROW(189, 'Комплект ременя ГРМ з роликами для Chevrolet Lacetti 1.6', 'Ремінь-Сервіс'),
    ROW(190, 'Комплект ременя ГРМ з роликами для Renault Logan II 1.6', 'Ремінь-Сервіс'),
    ROW(191, 'Комплект ременя ГРМ з роликами для Skoda Octavia A5 1.6 MPI', 'Ремінь-Сервіс'),
    ROW(192, 'Комплект ременя ГРМ з роликами для Ford Focus II 1.6', 'Ремінь-Сервіс'),
    ROW(193, 'Ремінь приводу допоміжних агрегатів для Chevrolet Lacetti 1.6', 'Ремінь-Сервіс'),
    ROW(194, 'Ремінь приводу допоміжних агрегатів для Renault Logan II 1.6', 'Ремінь-Сервіс'),
    ROW(195, 'Ремінь приводу допоміжних агрегатів для Skoda Octavia A5 1.6 MPI', 'Ремінь-Сервіс'),
    ROW(196, 'Ремінь приводу допоміжних агрегатів для Ford Focus II 1.6', 'Ремінь-Сервіс'),
    ROW(197, 'Ремінь приводу допоміжних агрегатів для Mazda 3 BL 1.6', 'Ремінь-Сервіс'),
    ROW(198, 'Натяжний ролик приводного ременя для Skoda Octavia A5 1.6 MPI', 'Ремінь-Сервіс'),
    ROW(199, 'Натяжний ролик приводного ременя для Ford Focus II 1.6', 'Ремінь-Сервіс'),
    ROW(200, 'Натяжний ролик приводного ременя для Mazda 3 BL 1.6', 'Ремінь-Сервіс'),
    ROW(38, 'Прокладка клапанної кришки для Daewoo Lanos 1.5', 'МоторДеталь'),
    ROW(39, 'Прокладка клапанної кришки для Chevrolet Lacetti 1.6', 'МоторДеталь'),
    ROW(40, 'Прокладка клапанної кришки для Ford Focus II 1.6', 'МоторДеталь'),
    ROW(41, 'Прокладка клапанної кришки для Toyota Corolla E150 1.6', 'МоторДеталь'),
    ROW(42, 'Термостат для Daewoo Lanos 1.5', 'МоторДеталь'),
    ROW(43, 'Термостат для Renault Logan II 1.6', 'МоторДеталь'),
    ROW(44, 'Термостат для Skoda Octavia A5 1.6 MPI', 'МоторДеталь'),
    ROW(45, 'Водяний насос для Chevrolet Lacetti 1.6', 'МоторДеталь'),
    ROW(46, 'Водяний насос для Skoda Octavia A5 1.6 MPI', 'МоторДеталь'),
    ROW(47, 'Водяний насос для Ford Focus II 1.6', 'МоторДеталь')
) AS v(SparePartID, Name, SupplierName)
JOIN auto_workshop_web.supplier AS s ON s.Name = v.SupplierName
WHERE @ready AND @added_suppliers = 6 AND @added_types = 21;
SET @added_parts = ROW_COUNT();

SELECT COUNT(*), COUNT(DISTINCT Name), COUNT(DISTINCT Phone),
       COUNT(CASE WHEN TRIM(Name) = '' OR Phone NOT REGEXP '^[+]380[0-9]{9}$' THEN 1 END)
INTO @suppliers, @supplier_names, @phones, @bad_suppliers
FROM auto_workshop_web.supplier;

SELECT COUNT(*), COUNT(DISTINCT Name),
       COUNT(CASE WHEN TRIM(Name) = '' OR BasePrice <= 0 OR StandardDuration <= 0 THEN 1 END)
INTO @types, @type_names, @bad_types
FROM auto_workshop_web.worktype;

SELECT COUNT(*), COUNT(DISTINCT p.Name), COUNT(DISTINCT s.SupplierID),
       COUNT(CASE WHEN TRIM(p.Name) = '' OR s.SupplierID IS NULL THEN 1 END)
INTO @parts, @part_names, @linked_suppliers, @bad_parts
FROM auto_workshop_web.sparepart AS p
LEFT JOIN auto_workshop_web.supplier AS s ON s.SupplierID = p.SupplierID;

SELECT 'supplier' AS catalog, @added_suppliers AS added, @suppliers AS total, 10 AS expected,
       @suppliers - @supplier_names AS duplicate_names, @bad_suppliers AS invalid_rows
UNION ALL
SELECT 'worktype', @added_types, @types, 30, @types - @type_names, @bad_types
UNION ALL
SELECT 'sparepart', @added_parts, @parts, 200, @parts - @part_names, @bad_parts;

SELECT s.SupplierID, s.Name, COUNT(p.SparePartID) AS part_count
FROM auto_workshop_web.supplier AS s
LEFT JOIN auto_workshop_web.sparepart AS p ON p.SupplierID = s.SupplierID
GROUP BY s.SupplierID, s.Name
ORDER BY s.SupplierID;

-- Без створення процедури: фіксуємо тільки повний і перевірений набір.
SET @finish = IF(
    @ready AND @added_suppliers = 6 AND @added_types = 21 AND @added_parts = 189
    AND @suppliers = 10 AND @supplier_names = 10 AND @phones = 10 AND @bad_suppliers = 0
    AND @types = 30 AND @type_names = 30 AND @bad_types = 0
    AND @parts = 200 AND @part_names = 200 AND @linked_suppliers = 10 AND @bad_parts = 0,
    'COMMIT', 'ROLLBACK'
);
PREPARE finish_catalogs FROM @finish;
EXECUTE finish_catalogs;
DEALLOCATE PREPARE finish_catalogs;

SELECT @finish AS transaction_result,
       (SELECT COUNT(*) FROM auto_workshop_web.supplier) AS suppliers,
       (SELECT COUNT(*) FROM auto_workshop_web.worktype) AS work_types,
       (SELECT COUNT(*) FROM auto_workshop_web.sparepart) AS spare_parts;
