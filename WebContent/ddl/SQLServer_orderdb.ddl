CREATE DATABASE orders;
go

USE orders;
go

DROP TABLE email_code;
DROP TABLE review;
DROP TABLE shipment;
DROP TABLE productinventory;
DROP TABLE warehouse;
DROP TABLE orderproduct;
DROP TABLE incart;
DROP TABLE product;
DROP TABLE category;
DROP TABLE ordersummary;
DROP TABLE paymentmethod;
DROP TABLE customer;


CREATE TABLE customer (
    customerId          INT IDENTITY,
    firstName           VARCHAR(40),
    lastName            VARCHAR(40),
    email               VARCHAR(50),
    phonenum            VARCHAR(20),
    address             VARCHAR(50),
    city                VARCHAR(40),
    state               VARCHAR(20),
    postalCode          VARCHAR(20),
    country             VARCHAR(40),
    userid              VARCHAR(20),
    password            VARCHAR(30),
    isAdmin             BIT NOT NULL DEFAULT 0,    -- 1 = may use the admin pages (see adminAuth.jsp)
    emailVerified       BIT NOT NULL DEFAULT 0,    -- 1 once the customer has entered the code emailed to them (verifyEmail.jsp)
    PRIMARY KEY (customerId)
);

CREATE TABLE paymentmethod (
    paymentMethodId     INT IDENTITY,
    paymentType         VARCHAR(20),
    paymentNumber       VARCHAR(30),
    paymentExpiryDate   DATE,
    customerId          INT,
    PRIMARY KEY (paymentMethodId),
    FOREIGN KEY (customerId) REFERENCES customer(customerid)
        ON UPDATE CASCADE ON DELETE CASCADE 
);

CREATE TABLE ordersummary (
    orderId             INT IDENTITY,
    orderDate           DATETIME,
    totalAmount         DECIMAL(10,2),
    shiptoAddress       VARCHAR(50),
    shiptoCity          VARCHAR(40),
    shiptoState         VARCHAR(20),
    shiptoPostalCode    VARCHAR(20),
    shiptoCountry       VARCHAR(40),
    customerId          INT,
    PRIMARY KEY (orderId),
    FOREIGN KEY (customerId) REFERENCES customer(customerid)
        ON UPDATE CASCADE ON DELETE CASCADE 
);

CREATE TABLE category (
    categoryId          INT IDENTITY,
    categoryName        VARCHAR(50),    
    PRIMARY KEY (categoryId)
);

CREATE TABLE product (
    productId           INT IDENTITY,
    productName         VARCHAR(40),
    productPrice        DECIMAL(10,2),
    productImageURL     VARCHAR(100),
    productImage        VARBINARY(MAX),
    productDesc         VARCHAR(1000),
    categoryId          INT,
    PRIMARY KEY (productId),
    FOREIGN KEY (categoryId) REFERENCES category(categoryId)
);

CREATE TABLE orderproduct (
    orderId             INT,
    productId           INT,
    quantity            INT,
    price               DECIMAL(10,2),  
    PRIMARY KEY (orderId, productId),
    FOREIGN KEY (orderId) REFERENCES ordersummary(orderId)
        ON UPDATE CASCADE ON DELETE NO ACTION,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE NO ACTION
);

-- Each customer's saved shopping cart, so it is kept between sessions (see util.jsp)
CREATE TABLE incart (
    customerId          INT,
    productId           INT,
    quantity            INT,
    price               DECIMAL(10,2),
    PRIMARY KEY (customerId, productId),
    FOREIGN KEY (customerId) REFERENCES customer(customerId)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE CASCADE
);

CREATE TABLE warehouse (
    warehouseId         INT IDENTITY,
    warehouseName       VARCHAR(30),    
    PRIMARY KEY (warehouseId)
);

CREATE TABLE shipment (
    shipmentId          INT IDENTITY,
    shipmentDate        DATETIME,   
    shipmentDesc        VARCHAR(100),   
    warehouseId         INT, 
    PRIMARY KEY (shipmentId),
    FOREIGN KEY (warehouseId) REFERENCES warehouse(warehouseId)
        ON UPDATE CASCADE ON DELETE NO ACTION
);

CREATE TABLE productinventory ( 
    productId           INT,
    warehouseId         INT,
    quantity            INT,
    price               DECIMAL(10,2),  
    PRIMARY KEY (productId, warehouseId),   
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE NO ACTION,
    FOREIGN KEY (warehouseId) REFERENCES warehouse(warehouseId)
        ON UPDATE CASCADE ON DELETE NO ACTION
);

CREATE TABLE review (
    reviewId            INT IDENTITY,
    reviewRating        INT,
    reviewDate          DATETIME,   
    customerId          INT,
    productId           INT,
    reviewComment       VARCHAR(1000),          
    PRIMARY KEY (reviewId),
    UNIQUE (customerId, productId),                 -- one review per customer per product
    CHECK (reviewRating BETWEEN 1 AND 5),
    FOREIGN KEY (customerId) REFERENCES customer(customerId)
        ON UPDATE CASCADE ON DELETE CASCADE,
    FOREIGN KEY (productId) REFERENCES product(productId)
        ON UPDATE CASCADE ON DELETE CASCADE
);

-- Codes emailed to customers (email.jsp): password reset links and email verification codes.
-- A code works for a few minutes, once, and only while the customer still has the address it was sent to.
CREATE TABLE email_code(
    code        VARCHAR(255),       -- a random token in a reset link, or a 6-digit verification code
    customerId  INTEGER,
    template    VARCHAR(255),       -- PASSWORD_RESET or EMAIL_VERIFICATION
    email       VARCHAR(255),       -- the address it was sent to
    timeSent    DATETIME,
    PRIMARY KEY (code),
    FOREIGN KEY (customerId) REFERENCES customer(customerId) ON DELETE CASCADE
);

INSERT INTO category(categoryName) VALUES ('CPUs');
INSERT INTO category(categoryName) VALUES ('Graphics Cards');
INSERT INTO category(categoryName) VALUES ('Motherboards');
INSERT INTO category(categoryName) VALUES ('Memory');
INSERT INTO category(categoryName) VALUES ('Storage');
INSERT INTO category(categoryName) VALUES ('Power Supplies');
INSERT INTO category(categoryName) VALUES ('Cases');
INSERT INTO category(categoryName) VALUES ('Cooling');

-- CPUs
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('AMD Ryzen 7 9800X3D', 1, '8 cores / 16 threads, up to 5.2 GHz, 96 MB L3 cache. Socket AM5, 120 W. Cooler not included.', 479.00);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('AMD Ryzen 5 9600X', 1, '6 cores / 12 threads, up to 5.4 GHz. Socket AM5, 65 W. Cooler not included.', 249.00);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Intel Core Ultra 7 265K', 1, '20 cores (8P + 12E), up to 5.5 GHz. Socket LGA 1851, 125 W. Cooler not included.', 379.00);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Intel Core Ultra 5 245K', 1, '14 cores (6P + 8E), up to 5.2 GHz. Socket LGA 1851, 125 W. Cooler not included.', 299.00);
-- Graphics cards
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('NVIDIA GeForce RTX 5070 12GB', 2, '12 GB GDDR7, PCIe 5.0. 250 W, 650 W power supply recommended.', 549.00);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('NVIDIA GeForce RTX 5080 16GB', 2, '16 GB GDDR7, PCIe 5.0. 360 W, 850 W power supply recommended.', 999.00);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('AMD Radeon RX 9070 XT 16GB', 2, '16 GB GDDR6, PCIe 5.0. 304 W, 750 W power supply recommended.', 599.00);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('NVIDIA GeForce RTX 5060 Ti 16GB', 2, '16 GB GDDR7, PCIe 5.0. 180 W, 550 W power supply recommended.', 429.00);
-- Motherboards
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('ASUS TUF Gaming B650-PLUS WiFi', 3, 'Socket AM5, ATX. 4 x DDR5, PCIe 5.0 M.2, Wi-Fi 6, 2.5 Gb Ethernet.', 199.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('MSI MAG B850 Tomahawk WiFi', 3, 'Socket AM5, ATX. 4 x DDR5, PCIe 5.0 x16 and M.2, Wi-Fi 7, 5 Gb Ethernet.', 259.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Gigabyte Z890 Aorus Elite WiFi7', 3, 'Socket LGA 1851, ATX. 4 x DDR5, PCIe 5.0 x16 and M.2, Wi-Fi 7, 2.5 Gb Ethernet.', 289.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('ASRock B860M Pro RS WiFi', 3, 'Socket LGA 1851, micro-ATX. 4 x DDR5, Wi-Fi 6E, 2.5 Gb Ethernet.', 139.99);
-- Memory
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Corsair Vengeance 32GB DDR5-6000', 4, '2 x 16 GB kit, CL30. AMD EXPO and Intel XMP profiles.', 109.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('G.Skill Trident Z5 RGB 64GB DDR5-6400', 4, '2 x 32 GB kit, CL32, RGB lighting. Intel XMP profile.', 229.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Kingston Fury Beast 16GB DDR5-5600', 4, '2 x 8 GB kit, CL40. Good value for budget builds.', 54.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Corsair Vengeance LPX 32GB DDR4-3200', 4, '2 x 16 GB kit, CL16. For DDR4 motherboards.', 69.99);
-- Storage
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Samsung 990 Pro 2TB NVMe SSD', 5, 'M.2 2280, PCIe 4.0 x4. Up to 7,450 MB/s read.', 169.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('WD Black SN850X 1TB NVMe SSD', 5, 'M.2 2280, PCIe 4.0 x4. Up to 7,300 MB/s read.', 89.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Crucial P3 Plus 4TB NVMe SSD', 5, 'M.2 2280, PCIe 4.0 x4. Up to 5,000 MB/s read.', 239.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Seagate BarraCuda 4TB Hard Drive', 5, '3.5 inch SATA, 5,400 RPM. Bulk storage for media and backups.', 84.99);
-- Power supplies
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Corsair RM850e 850W Gold', 6, '80 Plus Gold, fully modular, ATX 3.1 with a 12V-2x6 GPU cable.', 119.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Seasonic Focus GX-750 750W Gold', 6, '80 Plus Gold, fully modular. Fan stays off at low load.', 109.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('be quiet! Pure Power 12 M 1000W', 6, '80 Plus Gold, fully modular, ATX 3.0. For high-end graphics cards.', 159.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('EVGA 600 BR 600W Bronze', 6, '80 Plus Bronze, non-modular. For budget builds.', 59.99);
-- Cases
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Fractal Design North', 7, 'ATX mid tower, wood front panel, mesh side. Two 140 mm fans included.', 139.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Lian Li O11 Dynamic EVO', 7, 'ATX dual-chamber case, glass front and side. Fans sold separately.', 159.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('NZXT H5 Flow', 7, 'ATX mid tower, mesh front panel. Two 120 mm fans included.', 94.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Corsair 4000D Airflow', 7, 'ATX mid tower, mesh front, glass side. Two 120 mm fans included.', 104.99);
-- Cooling
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Thermalright Peerless Assassin 120 SE', 8, 'Dual-tower air cooler, two 120 mm fans. Fits AM5 and LGA 1851.', 39.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Noctua NH-D15 chromax.black', 8, 'Dual-tower air cooler, two 140 mm fans. Very quiet.', 119.95);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Arctic Liquid Freezer III 360', 8, '360 mm all-in-one liquid cooler with three 120 mm fans.', 109.99);
INSERT product(productName, categoryId, productDesc, productPrice) VALUES ('Arctic P12 PWM PST Fan 5-Pack', 8, 'Five 120 mm PWM case fans that daisy-chain off one header.', 34.99);

INSERT INTO warehouse(warehouseName) VALUES ('Main warehouse');
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (1, 1, 8, 479.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (2, 1, 12, 249.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (3, 1, 6, 379.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (4, 1, 9, 299.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (5, 1, 7, 549.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (6, 1, 0, 999.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (7, 1, 3, 599.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (8, 1, 10, 429.00);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (9, 1, 6, 199.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (10, 1, 4, 259.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (11, 1, 5, 289.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (12, 1, 8, 139.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (13, 1, 20, 109.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (14, 1, 6, 229.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (15, 1, 15, 54.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (16, 1, 2, 69.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (17, 1, 14, 169.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (18, 1, 18, 89.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (19, 1, 7, 239.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (20, 1, 10, 84.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (21, 1, 9, 119.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (22, 1, 5, 109.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (23, 1, 3, 159.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (24, 1, 11, 59.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (25, 1, 4, 139.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (26, 1, 3, 159.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (27, 1, 8, 94.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (28, 1, 6, 104.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (29, 1, 25, 39.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (30, 1, 5, 119.95);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (31, 1, 4, 109.99);
INSERT INTO productInventory(productId, warehouseId, quantity, price) VALUES (32, 1, 30, 34.99);

INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Arnold', 'Anderson', 'a.anderson@gmail.com', '204-111-2222', '103 AnyWhere Street', 'Winnipeg', 'MB', 'R3X 45T', 'Canada', 'arnold' , '304Arnold!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Bobby', 'Brown', 'bobby.brown@hotmail.ca', '572-342-8911', '222 Bush Avenue', 'Boston', 'MA', '22222', 'United States', 'bobby' , '304Bobby!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Candace', 'Cole', 'cole@charity.org', '333-444-5555', '333 Central Crescent', 'Chicago', 'IL', '33333', 'United States', 'candace' , '304Candace!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Darren', 'Doe', 'oe@doe.com', '250-807-2222', '444 Dover Lane', 'Kelowna', 'BC', 'V1V 2X9', 'Canada', 'darren' , '304Darren!');
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password) VALUES ('Elizabeth', 'Elliott', 'engel@uiowa.edu', '555-666-7777', '555 Everwood Street', 'Iowa City', 'IA', '52241', 'United States', 'beth' , '304Beth!');

-- Store administrator: the only account that can open the admin pages (admin, reports, products, inventory)
INSERT INTO customer (firstName, lastName, email, phonenum, address, city, state, postalCode, country, userid, password, isAdmin) VALUES ('Store', 'Admin', 'admin@group42pcparts.ca', '250-555-0142', '42 Market Street', 'Kelowna', 'BC', 'V1Y 2B4', 'Canada', 'admin' , '304Admin!', 1);

-- The sample accounts count as verified, so the site never offers to email their made-up addresses
UPDATE customer SET emailVerified = 1;

-- Order 1 can be shipped as have enough inventory
DECLARE @orderId int
INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (1, '2019-10-15 10:25:55', 788.98)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 1, 1, 479.00)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 9, 1, 199.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 13, 1, 109.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (2, '2019-10-16 18:00:00', 788.97)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 7, 1, 599.00)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 21, 1, 119.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 32, 2, 34.99);

-- Order 3 cannot be shipped as do not have enough inventory for item 6 (the RTX 5080 is sold out)
INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (3, '2019-10-15 3:30:22', 1068.98)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 6, 1, 999.00)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 32, 2, 34.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (2, '2019-10-17 05:45:11', 1178.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 3, 1, 379.00)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 11, 1, 289.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 14, 1, 229.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 17, 1, 169.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 31, 1, 109.99);

INSERT INTO ordersummary (customerId, orderDate, totalAmount) VALUES (5, '2019-10-15 10:25:55', 977.96)
SELECT @orderId = @@IDENTITY
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 2, 1, 249.00)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 8, 1, 429.00)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 15, 1, 54.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 18, 1, 89.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 24, 1, 59.99)
INSERT INTO orderproduct (orderId, productId, quantity, price) VALUES (@orderId, 27, 1, 94.99);

-- Sample reviews, each by a customer who bought the product (review.jsp only accepts reviews from buyers)
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2019-10-20 09:12:00', 1, 1, 'Fastest gaming CPU I have owned. Frame rates jumped in every game, and it stays cool on a decent air cooler.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (4, '2019-10-21 18:40:00', 1, 13, 'Turned on EXPO in the BIOS and it ran at 6000 straight away. No RGB, which I prefer.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (4, '2019-10-22 12:05:00', 2, 7, 'Great 1440p card for the price. It is long, so check that it fits your case first.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2019-10-24 08:30:00', 2, 17, 'Very fast boot and load times. Took five minutes to install.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (3, '2019-10-25 16:20:00', 2, 3, 'Quick for compiling and video work, but it runs hot under full load. Get a good cooler.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2019-10-19 15:55:00', 3, 32, 'Quiet, cheap and easy to wire up since they daisy-chain. Great value.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (4, '2019-10-23 10:10:00', 5, 8, 'Handles 1080p and most 1440p games well. The 16 GB version was worth it.');
INSERT INTO review (reviewRating, reviewDate, customerId, productId, reviewComment) VALUES (5, '2019-10-25 19:45:00', 5, 27, 'Easy to build in, good airflow and plenty of room to hide cables.');

-- Product photos from Wikimedia Commons, used under the licences listed on credits.jsp
UPDATE Product SET productImageURL = 'img/1.jpg' WHERE ProductId = 1;
UPDATE Product SET productImageURL = 'img/2.jpg' WHERE ProductId = 2;
UPDATE Product SET productImageURL = 'img/3.jpg' WHERE ProductId = 3;
UPDATE Product SET productImageURL = 'img/4.jpg' WHERE ProductId = 4;
UPDATE Product SET productImageURL = 'img/5.jpg' WHERE ProductId = 5;
UPDATE Product SET productImageURL = 'img/6.jpg' WHERE ProductId = 6;
UPDATE Product SET productImageURL = 'img/7.jpg' WHERE ProductId = 7;
UPDATE Product SET productImageURL = 'img/8.jpg' WHERE ProductId = 8;
UPDATE Product SET productImageURL = 'img/9.jpg' WHERE ProductId = 9;
UPDATE Product SET productImageURL = 'img/10.jpg' WHERE ProductId = 10;
UPDATE Product SET productImageURL = 'img/11.jpg' WHERE ProductId = 11;
UPDATE Product SET productImageURL = 'img/12.jpg' WHERE ProductId = 12;
UPDATE Product SET productImageURL = 'img/13.jpg' WHERE ProductId = 13;
UPDATE Product SET productImageURL = 'img/14.jpg' WHERE ProductId = 14;
UPDATE Product SET productImageURL = 'img/15.jpg' WHERE ProductId = 15;
UPDATE Product SET productImageURL = 'img/16.jpg' WHERE ProductId = 16;
UPDATE Product SET productImageURL = 'img/17.jpg' WHERE ProductId = 17;
UPDATE Product SET productImageURL = 'img/18.jpg' WHERE ProductId = 18;
UPDATE Product SET productImageURL = 'img/19.jpg' WHERE ProductId = 19;
UPDATE Product SET productImageURL = 'img/20.jpg' WHERE ProductId = 20;
UPDATE Product SET productImageURL = 'img/21.jpg' WHERE ProductId = 21;
UPDATE Product SET productImageURL = 'img/22.jpg' WHERE ProductId = 22;
UPDATE Product SET productImageURL = 'img/23.jpg' WHERE ProductId = 23;
UPDATE Product SET productImageURL = 'img/24.jpg' WHERE ProductId = 24;
UPDATE Product SET productImageURL = 'img/25.jpg' WHERE ProductId = 25;
UPDATE Product SET productImageURL = 'img/26.jpg' WHERE ProductId = 26;
UPDATE Product SET productImageURL = 'img/27.jpg' WHERE ProductId = 27;
UPDATE Product SET productImageURL = 'img/28.jpg' WHERE ProductId = 28;
UPDATE Product SET productImageURL = 'img/29.jpg' WHERE ProductId = 29;
UPDATE Product SET productImageURL = 'img/30.jpg' WHERE ProductId = 30;
UPDATE Product SET productImageURL = 'img/31.jpg' WHERE ProductId = 31;
UPDATE Product SET productImageURL = 'img/32.jpg' WHERE ProductId = 32;

-- Product 1 also has a photo stored in the database itself (shown through displayImage.jsp)
UPDATE Product SET productImage = 0xffd8ffe000104a46494600010100000100010000ffdb004300090607080706090807080a0a090b0d160f0d0c0c0d1b14151016201d2222201d1f1f2428342c242631271f1f2d3d2d3135373a3a3a232b3f443f384334393a37ffdb0043010a0a0a0d0c0d1a0f0f1a37251f253737373737373737373737373737373737373737373737373737373737373737373737373737373737373737373737373737ffc00011080138016803012200021101031101ffc4001c0000010501010100000000000000000000000102030405060708ffc400381000020202010302040405030305010000010200030411051221314151061322610714327123428191a11552b11633c1243462d1f072ffc4001801010101010100000000000000000000000001020304ffc4001e11010101010003010101010000000000000001110212213103511361ffda000c03010002110311003f00f14891627798751084201e908420113ef161a27c0809163d6a63e9245c7ff71970d8af1554b7600cb24535fea20c8db2957b5692e25ea05c773f61f78ff935a0fadc4acf91637f3687da46493e4ee319f25cf9f4563e85ea3237cdb0fe9d28fb4ad09534e67773b662636108410847575bd8da4524fda0361148d1d44804211d5af5baa93a04e89f6816130cfe4db26c6e95fe51af321a697bec15d636c65de5b22b6e8c7c76dd483d3d650ad8a9ec48df6ed02efe42ba86f232114fb2f73151f06afd1535a47fba542362034be614990dd76b3050a09ec07a444087cef716c60c3ef18013e0415385d7e9007dc08e159f5d98da96d5d7d3f4fde5a56ad54331edbf0219d9b8896a932d43da489a6f1de4cabdbb89551a57f692a8d45d47e86a030a88ba1ad47087de026b515547930f4ef28e665041d287bc0bb65f5563b91b94ece4506c2ccc66663b63b8d90496d9f36cea3d84b0b6555a012aaa33781264c662600d93ec212c2610f51094568400263856c67375361241501e63be851e92e26c44149f02396a27cc537a2f8ef236c863fa7b4b89e49c5483cc436d49e3fc4a8cecde498d9719dab2d967f94489ed77f2c6470841084201084201096a8c1b6d5eaecabee64bf94c7abfef5db3ecb028424b906a2ffc1042fde4606cf98093480fc9e0061af9968ff1298aa2dcae40dec81fe2041146b7de24204e95061b1de5cc5c0bb21c251533b7b28dca78c97975f96ac7675af79ee3f0a7095f1fc5d1f32b5f9ec80b9d7ac0f31a7e05e63247cc5a456bece7bccac8f87f91a795af8cf905f26c3a455f59f41a5609d6809e37f1df336d1f18b5fc7da51f18050ebefeb25d6a6634f8ff00c2fc96556e473abacfaa523a8ff733687e1c70c29e83f3d9ff00de5e5cf863e2caf92c057cbe95b947d457c7f69d12e4a580323020fb199e7ae7af957ae3ae7ec788fc49c1a7c3fc9362ba9b411d48e4f9132ce4305e945551f613bbfc4ebe8ab99c42e81ff847a87f59c1e5256d91ac4ea6561b0a7c897cbde27f9ef3e5a8cb3391b24c4c86d1083c08eac74ed986ba65763b249f59a627d385ae0683112cd39eebdacfa87b8f329c92aa8d84fb0f30ad7a5d6c0194ef72c01b131a8b854dadf69a58f908fe0cb04e17de0751c3bc8725fe5a1302b67658ac7429ef32998b1249d98b639772c7d6364049e8a0d8476ed0c7a0d8c091da6bd54845f1021ab1d540dc98201e04711de1a328407bc231885f5840a05d57da46d7a8f1de57277e6248ba91ae63f68c249f26242104210804210804211c14980d849969dc9ebc72dfa549fd840a8118fa491693eb2da5049d01de6a61701c86591f2316c607d7a742061bd960fa4b1d7b48c9f79b5cd70d7f1b60a32d457695ea037e93185277f5301187948b1c6f1b95cae40c7c1a5adb3ede00f726769c5fe16e75e54e765d756ff96b1d47fbcdcfc2de07f25c7d9c95c0f5e56be5823f907aff0059d0fc63cc3709f0fe565d20fcf205551f666edbfe9dcc1f5e31cf636371bcc64e1605ad7d18eff2fe637f330f247db7b13bef84fe09e372f8da73b3af1926d1d5f2e9b3e85fb123d7de79b578d917b7f0e9b6c24f90a4ee751f0b607c51c7e50bb8da9ea563f5a5bfa1ff0071ff009f3062efe26f19c4714bc7d581855536b75b304d82c9e3bff59c4fd4aaa51154378d09ea1ccfc259bf12f2edc872360c74e8544a50f574281e367efb3fd66c70df04f11c6b2d828f9d68fe6b3bea0b25fae3ff000ffe15c8cacc4e4b91a9971eafaab571aeb6f7d7b4f550bda0aa00000d01e926aea67f03b7bc0cbe7b905e2385cacd73dd1084fbb1f13c02f77cabdedb4f53d8c5989f733d2ff18793e838bc4d4fb007ccb347fb4f3ac1a4d9601fde05ec0af270eb1918961471df5ef3b1e07e21fcc9547052c03eafb99cfd4800effa546ccaa6e38d55b903b13d9671ebf397af29f5e8fcff006bcf3e17dc43f19721fea7cd5d603b441d0bfd26353f3318a5e0f4907b472036dbaf249ef1335c35bd0bfa546a75cf4e1b97626e432d32154aa80c7bb6bd4ca10844924c85bb76896cff00071feed21c6afe65a07a0ee63f2db76748f0254578aac54ed490624205fc4cf7560b67711dc8de1d4053e667a9d1dc5662c7660363ea4eb702325fc0ab6db302f62d3d2a3b4b046847aa80b06d6a5159ceb7296466f41e95f32d659d567a6621d963bf3b812be458e7cc239295d6cc263ce3acfcaabc2124ad0961b1da69c93578ff00c3d9f312aa0313dfb47df695afa47ac82ab18760615685352f9d4ab7f487fa649a623641323705bc080c400f9928a818c5a9cfa6a58a9197bb184d3169fb4b15639760aa364f811d5952676bf03f09f9bb1b36c4eaaebfd235e4c09fe18f8196ead723910747b849d1f3f8fc5fc37c064e4a63542d2bd150d772c7c4e830ebe85274541f00ce5fe37f87791f886ec75a322baf1aa04f436fbb1f59479a7c3bcbd7c5f22b7e5638c9afd54f91f713d9f81e5f8de5b185b856a7481b65f057f71387c5fc326ea072730ebd91753a4e27e0be3f8c25aaf985c8d31eb2363da41e69f15e6dff00107c4793762d765a81be5d41149fa4769b9f0b7e1e65e55b5e4f340518ca7669dfd767d8fb09e9989c6e2622818f4226bfdaba97343501888b5a2a22855500003c01ed15915d4aba861ea186e3a102b8c3c753b5a501fb092aa2a8eca04921adc06fee211751c06c803cc0cde7794ab85e2eeceb86c20fa57fdc7d04f1fe57e3ff0088335dd572ce3d44f6aea1ad0fde75ff008b39e2cb31f88a9bb563e65baf7f413caf217a1fa49dc05bf332326e36e4daf6b9f2ce7666af117d2db04e9fd8cc38aa4a9da9d11eb03afb8f4d4107973b3fb4c8e66f5fa6943d93cebde67366e4b2e8dada91f597201ee4fac98ba9f18fcaaded3e75da55249249f264f92dd2ab50f4ee6579504210817b190d58ed691e7c4a4c49249f5962eca3652b581a025680421080421080fac6da6b61a8004cea13c19a353041b855fd8d6a35bc4aab94a5ba41ef2c8ee3704436a6c10663de9d1719bc46e66f214f6ea10aac1bb084894f684e78f44e8cad1ac75441b627b09d7711f08e56522b3ed41f48bf05f0472b2c5cebf403db73d73131d2945450000274795e45cffc30fc6d6aec7609d4d9f86fe0dc6ba85bae01891b3b927e29724a0578b49fac9d9d7a012b7c21f11b8a45379ee3b49d75399b5be38bddce5d57fd2f8029282b4f1ed3cdbe20e3970792b2aa97e9f204f52a73c3a96ea046a7997c4bc823f3169f200d49e5b362dfceceb3bf4c591defd2ba976ba52eadac0daf59979077611e8259d4ac5fcef376a5c0a6dcbccab1e9d97b18289f40f07c7d7c57194e320eeaa3abee678ffe1e59c762f2cf9bca5e952509b50de499ebfc4f2b8fcce37e6b0cb1a4b150586b7a94d5ef31645917d58b43dd7384aeb5ea663e8265637c4355fc1e4f2a6a35d35160818f76d78fee611b7af7915f938f8c9d5937d752fbd8c17fe6713ff55e666f114e36368f279561acb2ae85409edfd75ffdc79c1c2cbc2cecfe4c35d8b8759c7c52cc76ecbe5bee4b1ed2e0ea33b95aa9e1aee4b13a72ebad3a8047ecddf47bce2b23e30e7f32daa9c4c7af1be7bf4544544963bd762de6687c2fc85385553c55b7d750a01b328b9eef631ed5a8f5d7afeda97f8f56e63e2ec9cd707f2dc6afc9a411fcfea7fe7fc483a3c6adeac7aebb6c6b6c5501ac6f2c7d4c900ef160202768b0d0defd61008f6b53131aecbb8809529624c681b3391fc56e63fd3f85af8fa9b56e4fead7a2c0f2ce7b95b392e532731d8936b923ec3d262d8496ef2473b322d1260242108047d6c11c311bd47554596b6944b37f1ff23152d77fa99b416053b18bb963eb1b1cebd2dadee360108420108aa3664eb5861a85c578492ca9ab3dc76f791c208e41b602364b40d9816a94f11729fa2bd03de495761b9472acebb3ec214da58adaa77eb37e970d58d4e726b71d76d3a608d0121c95eb43258d6ee350ac1b14a39109673ead1ea021262ebdcb88e32ae3e854450081e92e66deb898765ce740095b3b95c4e387564d8aa3ee6715f197c6d899bc7be1e0bed9fe9247a09a61c5f379cfca72975ec760b697f68fc5a8aa82a74c3d655c3ac3b6e6aa2f4a4cdf6d4b9ee2e51ccdb8d8ce1dbbea735737ce6b2eb0f763b93f2161ea1583e7cca390fa5083fac9cf339f8d77fa5efe9b5e4322951bd19113b891c8a5dc28f59a636ace1d64f81b673d2a27bdfc3b80bc6f0d8b8a068a20eafdfd67957c0bc5ff00a873d482bba71beb6f6dfa4f64b51aca5911cd6c574180ee211c9fc49cee3365be23877a71d4b3045d87b3d013e80798bc6e20caab8ce20f7aa8abf37943d0b37e953fd4effa4e86ae230d38f184d507a7cb757973bdec9f5ef2dd35d08cff00256b56edd5d3adfdb728e38f0b9145b7d7c562b9fca566ba5d874fccb9ff00559b3e8a3b09738de079218552f22f437e51378b88a7f87d7e8ee7d4efbcdeb392c74bb22a258fe5ebebb580fa507b13eff69cb64fc6f712462e1d68bfeeb1cb11fd06a345ff00873e141c6e5366f217264e5ec942076527c9efe4ce812bc7c35b1874542c7363963adb1f2660f0b97cce7f179598ec1ecb074635614201eedffef699bff4ce51fe2729c8d357ff00dd85cff99075d57218970b4d3915d82a1b72a7617fac6719c8d1c963b5f8fd42b562bf50d4c0e4f1ebe27874e370dcd97653125b5a2ca3cca5c3e6be27c3f955a7fdeb2de8ac03ea440e978bcfbb3f2f259428c5a9ba1081dd8fbcd4d4a7c4610c1e3eaa07ea036c7dc9f32ef780fab4a4bbf6551b267847c79cd1e67e20c8b41dd559e8aff613d43e3fe73fd1f80b52b6d5f91f420f5efe67869db31261600bb88c351ebd86e4761eddbd60447cc754859bb0f1de325bc5a89d6dba430846861e1bb10cd6740240ed20e4022e53aa585ebafb024facb8a98b463dad659d6fd3f48df93322e3d3585f569217f8aec7649f78914c494109671f0dee1bf0232fa454fd1bef0189e65ba17723a68df7f32fd35748851f203a688954f1cc013d5da6a2ac461bed2a31db1b47424b5d5d3a9a0d50f3a8d358320a77b7cbaa671ee65ccf7fa82894e012ce0d9d16ebde568e43d2c0fb181d0a3ed62c8719c35624bb8556cd5ea43092dabd435085697e21669c9e5de947252aec403eb38f23bf697f3325b22eb2db0ed9d8926506f30ca6c7c86a1b63c4bcdca6d40d4ca840bbb36335ade25476ea6264ad605a022f93e6410096b0940ebb0ff28ed2acdcf83b887e679ba71c03f254f5dbfb081e9df875c49c0e18645ababb24f59dfb7a49b97e5f9639d6637138ccc89f49b057bd9f5efe26d721929c4f18f6aa03f2d42d69ee7d04e4ede7b9cbecaaa2bf96f9cc05616be9d9fdccb05df879f96c8e74ae7645846383f350b76d9f0343b48f86cf6a1b914c51f3337272ba2943e9e7ea3f61b9d0f1d875f0fc7db65d675d9dedbed3e58faccff83f8d4a311f92b57f8d924b02c35d29bffcf981a5471d8983c5bd39256caceecc8b2d3fadbc927facc5c5c45f882f0e285c7e1ea6fe1a22f49bc8f53af499dcd73f4f239cb4da2dff004eadb7f2eb201b88f727c09d070fcb5f9989916d5c7fcaa284e9a6b5d9676f403ed20a7cbb67f23c99e3b87b7e4538c805a55ba5767d3b7b0f4861fc24cb7a5d9f962d2a4315d13bfdc99470b87f8888b4a5a7105ce5ecdb8049fe9de741c470d6e1e264264653d97de346d0492a3edb8157057fd4f94cccf6ef554a69a3dbc773323e16c037f265d81355077dfc6fd27638387560e22e3520f42fa9f27f792518f4e3a914d4a80f73d23cc096281123840e3be34f84aff883268b6bc9e85ac6ba35fe679c7c5dc362f057d5895585efe9dd93dcf332130f0edc9b4e96b5267cf3cee7d9ca72b91976127adcebec3d2155091ad0f1207249dfa4b5562d96a12be268f07f0eb72993f25f216a03cefcc8630d17a980f79a38898ebff79fc7a6e49f127135f11c89c6a6ef9aa06cb7b4cb512a35b3adc7b968a71947d23ea61ea60b8c9fa9fb9906055b3b32ce65a2aa4fb9f104feb2724afce6e9f022509f32d55919ee65fe36b049730343b554f6eda1312f7ebb59bef3433efd2748332e04b4ded51f71ed3531b2ebb3409d198d14120ec40e8f608ec62813270b2987d2c66a56e0894a56f1a915adf2d09325244cfe4add2f483033ee7ebb0b48e10901084206971d6f6e926684c4c57e9b26dd67680c29da108b08180dde31fda48476dc898ecc2100df89731309adee7c48f1aaeb603d4cdfe8af1f140274c440c1cbc7151ec772acb396fb6d6e3b8bc0bf93ceab13157aacb0e87dbef091540d9d09ed3f873f0f1e2389191909acac91d4c0f955f4131fe16fc3b18b995e5f2d62dbf2cf52d4a3b13f79e8e340000768561e683c9f3d4e2689c7c4fe2dbdbb16f411d99819395f12e2e4b57ffa5c74df5123bb773e26d01a0742384ba2972b84dc8621c5171a91d87cc2176597dbed2cb515be39c72baa8a747483aede3524f31479f4120a78dc571f8baf91854211e0f4027fb99735af1e2233a2025d95428d924eb42563c9e1f50517ab1e8ebfa413f4fbc0b70941b93aba1deb5660b5fccd91a1fb7ef2ce2d965b50b2c4e8eaee17d75f7813c2022c0045808bd4a88cee74aa366070df8a9cc7e4f8a5c0a9b565e7ead7b4f23a50d96003d4cdaf8e3973cb73f7d81b75d67a13f612871b5edbac8f122b4f1aa0a1500ec3cc4aec6a326cc946e90a3d2484fcba0b7ab76133f96bbe4e2ad4bfa9fcc8acbcbca7cac9b2db0ecb1f59157f536a4724afb02c66996863e4d54a90c7b8957372be7b00bd944ac7b989009225ce834a74247080acc58ed8ee24210084228f301d56c30d4d5c773d2267529f54d0a97b42ac33e94f798f95675da7d84d2bf7f2cea660c7b58fe9810c2595c3b0993a71e75de119f14027c0266aa71e3da594c245f685c6661e33338244d9ad3a5408eaab54f023da037a7b422c20738eda12251b31cc19db4a093ec047ad6d5beac52a7d88846b7118fd4dd6478927277f592817c48f1f34518fd283ea324a57e6eedb0425fe30ee0c1b6c353d43f09b831562dbcb5e9f5dbf455bf45f53380a715f95e629c3a077b1c2f6f4f79ef9c7e257818346252004a9028d42a7816553f5103f7311982a966f006ccc5ba9cae4722ef994db4a7cb28877fca46cebd89ec206964f25898d51b2cb0b0001d202c7b8dfa7dbbc8f2f94af1edaab542e5d7adcf56be5a7fb889530387bab6097320c70a36036d9cf920fdbb01fb0961f8b16e4bbda4582e1ab891ada83b0a3ede3fa0fbca1f772f456158576b2b275860ba1ade87f53e91b8bc9db7d859b1c2529582ff56dbacf8512c0e3f17a9ddeaeb677161eb3d5dc761a1e9a966ba92a5e9ad1547b28d48282e18547415fd7924b5ede401ec37ebe9fde23e0db6841f456847d407f281fa544d28a2066a712a7185375a48d02dd235b334c00140f6842011444d47402739f1ff30388f87ede96d5b70e94feb3a551bfd84f16fc54e64e7f35f94adb7563f6edef038b5dd8fb3dc9337b0abe9ad57d4ccae3eaeb7d9f026e55aad19cfa0ed25585b0f55c17f9504e7b91bfe7e53107e91d84d8cabbe461bb13f53ce7a2149247fa542c4ac6db7ed11cf5126543610840211c8bd4752e574a903b40a4013e92c554165d112da62ecf8962ba82f6d40a430874fb98d188c0f89b15a0f68e3589466558e54cb4abaed2665022012291501f32415281e23403b92781de0356b022eb67b450c0c3a94772650a1750913e4a03a1152cea904822982c79580c1081ed081071e2ac4ca4b1d030129f399d5e66796ad02a81a92e6da2aa8b7afa4c4249249f2605cc650ee04d1ccb063e3681ee44c64735aec1d18fa96fcec8ae85dbbd8c1547dcc32f41fc24e1fe65f7f2f7aec27f0eadfbfa99ea04ecccfe038d4e1f87c6c2ac7fdb41d47ddbd4cbe2552fac50227ac0ba28db32a8f7275207788b18aeaea4a30600eb60fac8db2535f4ab378f03cee04d1d2b5992175d23c776ea0410230597b0d68fb1d2fafbc0b910b01ea25515dae7eb27bf9d9f692a6301aea24e8409c1dc589a8b016296441bb1d547b93051eb3c6bf113e24cbcae5adc3c6bd928a7e93d075b303d479bf8838fe3f8bc9b57211ac553a00facf9f72ee7cccbb2e73b7b1cb1feb21b2cb5bf5d8c7f73b89559d0e188d8915b78547cbac6c7732dd9dca543f7322c5caa6dad482011e862597a56b658581623b6a419dcc5dd770ad7c2ccd3e64b6b162cc7c991a0ea69a43bf4d7af53238fb0edbf68c804211ca36604d42f79a1557e257a13c7697ea5d0105488ba92aaecc6892af8942eb5e23498e323720410c63b322b6f5afc985967482663655c6cb0f7ed20d23c822f822416f23bf1336281b302e7e7dbd0191be6587ed22d402963a126b5793d2db1dc779b388a7a46e52c3c6d1d9135514289512288e63a1181b511db62046cf08d6d0840c8e4eeebb4203d965351b2041896624f931cbf4aee108e7675ed3b5fc2be1c67734d9d6aeeac41b1bf573e27113aff0085fe2fbf87c0ab8de3b091efbaedbd8e7f51274000207b4ef72be5dad5854a8a8b18f6ea3d80125afa8a8eaf3aeffbccefaf2b2acbe835b8ad85615c6c6b7e47f98118b722ca9d9d9c952ac1436ba94f9ff8ff0031551d47456b55f7b753e9bbf40f41fe4c5a3296cb912ed332bb01774eba46bb74ff007126e3c54c5a9aa9dd20f51677db13bedff102dd6129a952cd2b3ed980efdcf9820a96b16aa127b95d9efb31978a2c666b1f7b52bd8f803cc517566bd8acb05235beda301c2edd854ae8fa1f3b11a5efd91dfb76ec20d90c884a200a3bf6efb10365ac41008047803c1813e3ab05dbefa8f9dc9a5654771f56c7ee7c49ea4e840bbdfb980f8ba882494af5b81033fe23e41388e0b232dce9ba4851ee67cf99777ceb1ec7eeee4b13f79e8ff8c1ccf5dd4f194bfd29f53813cb6d3da151963b818908428623c123f68e16303bd93fbc64202b3751dc7a0e942d18a3a8ea3ec3e17da0fb4c312108049685d9914bb8d5f6102cd2b2e2090d4b2ca2e8ca2554edb8e80f10dc06b7612bbb7792dad2bb1edb8555cdb3a535328f796736ceab352b48823d07ac6496afa88500c95ae734aaa58e84bf8b89ea449b130fb0244bc1422c48bd542aa1048df2429d6e332f202ef46660b1adbbb789596c259d423cb6877322c65d208dca6e95810e564f4fac2665ee59cc210c036751ce7d07a413b02d1a4ee024ea7f0df8d39ff12d3615dd78c3e6b7efe9fe672d3d97f0c387fc8709f9ab5757651eb3bf45f4103abca665c72b511f32cfa53f7f794aac62aeb65ac951403a943efe9d6b7dbde379076c8b6dad1545558e83637853e4ff00e04acd5b259bbb76ab150ca5b477d3d97ffde2512d61858dd4ea36dfc3751a0801eec7f6f03735716915d21474f71fa97d47a7f599d4e32fe68257f282b0566543b5ec7c7f99ae0aa8ee40904230ead6bea3db5e7d23d6aad4f6511e1d5fb2303db7da47f347cc09a3b3b8120007600003c011c242f6953a51bd76807b763a5763502d6a288dac1e81d5e7d63a0288b9390983c7df9761002293de08366713f8b1cd0c4e3538ea5b4f6fead7b40f2de773df93e53232ac3beb73afda6558093da4c7b988476854057420aa5888b679004968a55cfd4fa3087d78aa4fd6fda4f8bc72da4966fa77af31e2ba3e4840c4d9bed3468c7c7aa8667b3bf4ec77915979d8f563ddd351d803bcce63b3b96325fc8f795a56608423dab655d985152f5389a5424a58c06f6669d4a0f8812a0d6a5945d891a24987612800884e8c5dea31fc408ed6d995726c0a87bc95dbbccdceb37d840a8edd4c4c6c22aa9660079902a2358dd2a3bcd9c0c1e900b0871d8806891354008bda03741174251cbc90a08063f33242a9d19857ded6b1efda50645c6d63dfb4761aedf721552c7b09a585495036245c5fabe949473acf32e587a52646659b3a8158f7308aa85bd8424d8b39b4afdbe98c8a4ec9312565a9f0cf14fccf358d86a3e966dd87d94799efa47e530cae3d64f42691547f69c3fe14f07f95e3ece52e5d5b91dabdfa20f5fea67a00818576164dd5a2d355aa0f771638009f7d49578bcb754f99656bd2a14772481bff0099b23c4581530f11b191c170ecde0eb5aeda82618ac01f335b27cfa93e4c9ec466651bd2faf7ef0b6a361fd400d76edeb01b59ad01d36f7dfb0f48e6f975153aee7b0f78ab48520f513a31e5558ed8024408a8b45a76b5e81f24cb110285f0008e8042114406db6ae354f6b9d2a8df79e0df17f2edcc7357dfd5bad4f4a7ec27b8f2f8473f8fb7195ca97046c4f32e63e08c7e1f8dbb2722f66603609858e000ef11cfac5deb7a915a7b6b72060018924ea5bc718eba6209d7995ebf96ac0b7712ed3938f582bf2c1dc113d231f23236bf4a812ae4e5aeca2a9d03ef2776a69c32cbfada6513b3b8853ac7ea6dc64212a25c74ea7d9f023f29fb851fd63e91f2ebd9fde5676ea627de02062be0cb3466321fabc4ab081bd8d9b5b8ee65b16291d8ce5d490760cb2329d1468f781d0f991dada133f0f38b9e9696ac7eaf12886d6d2926645cfd76132fe6d9d2844ce442eda5f320114bb6946ccd5c2c2d68b0ef25e3f0828058779a5a541012b408b2a66e50ac11b8b95981148066164de6e6fb4a0bef6b58f7ed218424163194bbfda6c509d2b29e055a03b4d13f4ac35aab96fa5d4c7b4edc997b36cf333a10bb844842689adf0bf0d6f3bcc5187582109eab5bfda83c99adf09fc177f3f88f96f7fc8a83f4a6d37d7ef3d43e1af8730f80a1d71febbadd7ccb1868903c01ec206c62d15e3515d34a85aeb50aaa3d00934688a083b1e7501c0c04045806a2889e9160116290146dc851f794b2397e3f1cff00172ab1affe4205c8b306ff008bb86a77bcb43af63336efc44e1ab240b0b7ed03b0d4701da647c3fce637398e6fc5df403aee26b83e90147733cbbf15798365d5f1f53761ddf53d2b91c85c2e3edc8b080154cf9ff98cd6e4b94bf258efad8ebf685515acb788b56135b784275d5eb2ed15e977a925aba0a17f56e41633fe136c3e2ce61bc13ad8139ca90b38137b96e4ee6c34c56725479132680029732c29996de107a4ad1cedd4e5bde36104756bd6e046c9f1b4092603b21ba502895a3ee6ea731900842101444308409f1b61b73451b63bca342f612fd2bb8552ca0d6d9a512f71f87d3dd84b35632efa889676a8bda10e1a45ed2866e574a9ef172f31541d198b9171b5b7bed284bad6b1bb9ed228424049295eab048e5ec1a77a2440d2c4ac2a83a8fc96e959220e9594336dec6159d94fd4fa904563b6262420842103e8ae2b02ae378ea30e91aaea40a3eff79699d2b46b2c754451b2cc7400fb98aa77a9e67f8b7cc39cea785a6cd57520b32029f2e7b807f61dff00ac0eeb2fe28e070d49b794c5661fcb5d818ff898d93f88fc2d23f83f32dd7fb53ccf192acbdc0fed0f987503d432bf15285ed460d87d8b3012ae2fe26e5e466d142605656cb154edcefb9d4f359d4fe1df14dc87c47458cbbab1ff0088c7efe903dcf7b9cbfe20fc416703c522e2b01959048427f940f267555275301e07acf12fc4be6872df12da2a6de3e28f955fb76f27fbc0c6ccf88b99caff00dc72190e3d8bccf7c9b2ceef6393f768c1601f78c7e93dd7fb40198b1ee62282c400364f8892d7197d58f9b55b7af52236c881eddf87dc79c0e06a565d330d99d5aa85059ce947926799d3f895898f42d7550c401db4265731f88d999b4b558a86b07b6cc0d4fc4ff8a95d4f1b86fe7f5907c09e635d9d2c372c325b976358c4bbb1d927bee57c8a1ea3a65322b4f1ef56006e4fb058bfa09835332b000cbd76414a3a41ee6055cbb4db713e918d6ff0fa448fd6006c132a1210840228247889080422ebb40a9101211caa4f7d469804720db46c9681b6816a85f134684f12a632779a083a442a6d684a199921011b962db7e9207998997d6f678244a88adb5ac6d93da472414d87f963c63587d2410425a5c363e648b824fbc2e29a2f530136f06bd01da458f83d277a9a55d410406d9fa4cc6ce2ddf5371d763529db8dd47c40c208c7d0c70a9cfa4d85c3fb494620f68189f21e1373f283da103d86cf89f84c0aecbaecec7b0d6a58569602cc47a0fde78572bc85dc9723939f927776458d637d893e3fa789d437c07c9ffa2e37258c5721ada858f8e069d77edef392b57a6c65b4146074411dc7f48445f3083b11ac4377d68c7bd5a1d40865f7122804d9e0be21e4786aec4e3dd5039db315d998d2c63b687707e93b30376ef8c7e21b8b29cfb0023440d0982e0bbb6cedbc93f796cd2ec18fcb7fa3458f49f07c4d5c9f82b9aa316bc81529aec5ea0a0fd437ee207345083e23668e5606661d5bcca8aa6f409f3b99e7cc049252bd4f239b5c6f135ddd2d6642274af5b77f03da0564a11ba36c0020f7d783ed0a712db4ea94673eca3737f1389c317522db810ffc5200f004ee7e09e171c8bb38563a6e3f48235da0793d17df876fd5530d1ee089b38f7d198a4d949ead76ed3d4793f85f1329cb7ca504fda61723c6f1bc2d0d63f40603b40f39cac3143358c3a77e04cbb5faceff00b4d0e6b3ce65ec5474a6fb0997008f61a503de2563660e76dfb406c210804211ea9b80e512c575f546d75cb74242a0bd0575ca134b3576b336104b78e9e256ad7a9c09ab8d49d0854f8ca352cfa46d49a93aaca880d5b8d186a4f8974288a08102a8c441e91463afb4b05a288108a147a472d2bed2682c06840be910c7b464000885440d8048dae1ef0240a047684adf3c7bc636481eb02e7684a3f9a1ef081edb883e56153583b0b5a81fda737cf7c21c6726cf736385bd8ecbaf624fde65703f883815f1b4d3caadc9915a052c8bd41f5e0fda4999f897c62237e571326d7d1e9ea01413f7ef0382f8a788a784cb1895bb1b0a87704fe907c0ff00ccc197794e46fe4f36fcbca3bbae72cc478fd87da5290498e14dc81ff4efb89bd8b754bd2cf8df4bddbb81d92147e953dc6c7ff52ae17175594d2d75caaf682e35d5b441e49edffed4bf4e2f1bd28ee5beb06f2347e8ad77a0093df7ff00881b7f0a81c8f33898d755427f19eeb94aa9d900f4a8f5206ffe3da7a9e49a52926e645451dcb1d013e79198e2f6c8c7d50dd6594d5f495dfa0fb08b919d9d70d5f957b29f477241835b5f1e7354729c8fcac21ffa6a361587f39f533958e66dfa46c09b1b1ecc87e9a86c89bbc7f1d9b60ab49aeadabf9fd3f7fb4a7c467362d16d49a56b35b63ed344f38ffc56ead1b53a068fe88162be33255692cc01ea3dbff84e928fc44c7e3f1863578ec4d7f4f61da7116f2d639043eb49d1afb4ca6d063aef08efb3ff00136fb50ae3d0549f526719c9f3397c95bd795696f651e04a0c9bf11a2b63e906876ea310024f68f1537b4b3451ef079443d3f2ebfbc824f947ebe91e92082084210a722f5196ab491d2bda5bad603eb412645d46a8d0dc46bc21942de9d4b331e8604cbcd920895edbd7522ea3a542b779af8cea5661b5a49edda4b4e5327981d00d472b81e66663e575f83b8fbef2a360ca8d3f9835d8c633cc8a73ba9b53411fad604c1bbc91584af1cad02cee2750119d5da56beee9816fac188c7b7699c32bbf996132030f3023c8b08dea527c820f9972e1d533efa8c00e493eb227c923d6566054e8c6c826390f090c204ec49323653e92f6f0479763af611a6ec21e11da567da8f498e55dc57b496257e91e8227cd7ff748bed696e70814a7511d813b3a1edfb40d96b6ff0086bdceff004c86bb2fb0e9093ea74234dcc7cbb426749ddbe48f98ea0d8c76a35d87de2a3d97e337cc7d9eb1ad9f12a33757924fef101d7885cf49cd03d58455ad14efac483a8fb4b37d269a11d88ea6f483c7fe8d57fee96168c7e9db3f799dd47de26e09cb4f5883f9a55c9b2b075578f795612e987fcc68a2e61ed23848644c2f3eb17f30641085c87bb06fde3210804728d989d27da58c7a893de04d4a6e5cad22d34e84b295ca23f95d4ba99b9b8f621d8dcdb55d46df52d8ba220731b3ef126a5f8006c81285b4b567ed208a10840bb84ba1b9265b8092bd36f4a891df6759fb4062b74b0334f1723b0d99951cae54f6303a15b034917bcc4c7c93b0099a745c081de555976d2ccdcbb7ccbee76b3372eb277a8140dadd5b064d56511d8caeca54e8c6c88d5af2430f3253a7131d58a9ec65cc7bfde14fbe9041941d0a1d4d6243895eda7aa5467c2586c722120b1918cb67d49d9bfe650652a4861a226b1322ba85b87b37bca33611f656d5b698464834547e578f2fe2cb3b4ce9364643de47576551d80f490c02108409f0ab165e37e07731d9d77cdb8e8ed57b091d3b3b00f4ee36cad93cf8f780c84210140d9d081047989260458ba3e60430920a9c8d858d2ac3c8301b08bd27da2f41802af51d4b94e3061e24345677e26963aea5112e27da58ae8e9d769640ede228100ac09288c58e80fd8d4698910c06bebc4a79140604812e1113a60613e236cea44d4b2ce84d4a47890598c0fa460c2e86f68153ed359f13ed226c6d7a40cc84bb6631f695da87590463b19731ed2352a846f5126a81dc351ad4bec495aa0c3c4ad8fbed2f567b4a8cbc9c5ec7b4cdb2b2874674d656184cec8c6defb40c78face8c9db17460b41064226a5ccb68a1a55a90832ed4352c291a91af10963d2108a04ea37ab4210810d8a1f61bc4aef415f07708408fa5bda21842409084203eadf5803d66a2d5d346dd7c8f51084b0675f4f4775f06430848093d03de108172bd0110d609f1084a877c8057623451de108162aa743b49d135da10813a88ed4210a503508420112108526a2c2108586a109509d0234d40c21154d6a81f490b63298424103e2c62d1af48421566a4d4b2908409231d418421103520c61a04210a054049157508421f0842547fffd9 WHERE ProductId = 1;