CREATE DATABASE orders;
go

USE orders;
go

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
