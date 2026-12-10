<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%-- Who took each product photo in img/ and under which licence. Linked from the footer. --%>
<!DOCTYPE html>
<html lang="en">
<head>
	<%@ include file="head.jsp" %>
	<title>Photo Credits &middot; Group 42 PC Parts</title>
</head>
<body>

<%@ include file="header.jsp" %>

<main class="page">
	<div class="page-head">
		<h1>Photo credits</h1>
		<p class="lede">Our product photos come from Wikimedia Commons and are used under the licences below. Each one has been cropped and resized for this site. Where Commons had no photo of the exact part, the photo shows a similar model.</p>
	</div>

	<section class="card">
		<div class="table-wrap">
			<table class="table">
				<thead>
					<tr>
						<th>Product</th>
						<th>Photo</th>
						<th>Author</th>
						<th>Licence</th>
					</tr>
				</thead>
				<tbody>
					<tr>
						<td><a href="product.jsp?id=1">AMD Ryzen 7 9800X3D</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:AMD_Ryzen_9_7900X.jpg">AMD Ryzen 9 7900X</a></td>
						<td>CristoCalis</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=2">AMD Ryzen 5 9600X</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:AMD_Ryzen_5_7600_top_IMGP6773_smial_wp.jpg">AMD Ryzen 5 7600 top IMGP6773 smial wp</a></td>
						<td>Smial</td>
						<td><a href="http://artlibre.org/licence/lal/en" rel="license">FAL</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=3">Intel Core Ultra 7 265K</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Intel_i9-14900K.webp">Intel i9-14900K</a></td>
						<td>ArtyomK2707</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=4">Intel Core Ultra 5 245K</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Intel_Core_i5_13600K.jpg">Intel Core i5 13600K</a></td>
						<td>4300streetcar</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=5">NVIDIA GeForce RTX 5070 12GB</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:CHE_TITANO,_MSI_SVELA_LE_RTX_50_CUSTOM!_%F0%9F%94%A5_(1920p_25fps_VP9_LQ-152kbit_Opus)-00.02.56.800.png">CHE TITANO, MSI SVELA LE RTX 50 CUSTOM! 🔥 (1920p 25fps VP9 LQ-152kb…</a></td>
						<td>MoreThanTech</td>
						<td><a href="https://creativecommons.org/licenses/by/3.0" rel="license">CC BY 3.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=6">NVIDIA GeForce RTX 5080 16GB</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:RTX_5080_FE%E9%A6%96%E5%8F%91%E8%AF%84%E6%B5%8B%EF%BC%9A%E8%B5%9B%E5%8D%9A%E5%B7%A5%E8%89%BA%E5%93%81_(2160p_60fps_VP9-128kbit_AAC)-00.02.11.124.png">RTX 5080 FE首发评测：赛博工艺品 (2160p 60fps VP9-128kbit AAC)-00.02.11.124</a></td>
						<td>极客湾Geekerwan</td>
						<td><a href="https://creativecommons.org/licenses/by/3.0" rel="license">CC BY 3.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=7">AMD Radeon RX 9070 XT 16GB</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Sapphire_Pulse_Radeon_RX_9070_XT_-_L%C3%BCfter_2.jpg">Sapphire Pulse Radeon RX 9070 XT - Lüfter 2</a></td>
						<td>Chaddy</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=8">NVIDIA GeForce RTX 5060 Ti 16GB</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Nvidia_GeForce_RTX_5060_Ti_16GB,_PNY_Overclocked_Dual_Fan,_front.jpg">Nvidia GeForce RTX 5060 Ti 16GB, PNY Overclocked Dual Fan, front</a></td>
						<td>FreeMediaKid!</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=9">ASUS TUF Gaming B650-PLUS WiFi</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:ASUS_TUF_B450-PLUS_GAMING_20181221.jpg">ASUS TUF B450-PLUS GAMING 20181221</a></td>
						<td>Tiia Monto</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=10">MSI MAG B850 Tomahawk WiFi</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:MSI_B550_Tomahawk_19354.jpg">MSI B550 Tomahawk 19354</a></td>
						<td>Michael Wolf (Webseite)</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/3.0" rel="license">CC BY-SA 3.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=11">Gigabyte Z890 Aorus Elite WiFi7</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:GIGABYTE_P55-UD6_Motherboard_Unboxed_-5031.jpg">GIGABYTE P55-UD6 Motherboard Unboxed -5031</a></td>
						<td>Axel Bührmann</td>
						<td><a href="https://creativecommons.org/licenses/by/2.0" rel="license">CC BY 2.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=12">ASRock B860M Pro RS WiFi</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:2023_P%C5%82yta_g%C5%82%C3%B3wna_ASRock_A320M-DVS.jpg">2023 Płyta główna ASRock A320M-DVS</a></td>
						<td>Jacek Halicki</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=13">Corsair Vengeance 32GB DDR5-6000</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:2023_Pami%C4%99ci_Corsair_Vengeance_RGB.jpg">2023 Pamięci Corsair Vengeance RGB</a></td>
						<td>Jacek Halicki</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=14">G.Skill Trident Z5 RGB 64GB DDR5-6400</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Tridentz_red_RAM.JPG">Tridentz red RAM</a></td>
						<td>Geni</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=15">Kingston Fury Beast 16GB DDR5-5600</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:HX318C10FB-8_rear_20160503.jpg">HX318C10FB-8 rear 20160503</a></td>
						<td>Kenming Wang</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/2.0" rel="license">CC BY-SA 2.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=16">Corsair Vengeance LPX 32GB DDR4-3200</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:2*8Go_DDR4_Corsair_-_2018-05-08.jpg">2*8Go DDR4 Corsair - 2018-05-08</a></td>
						<td>Bretwa</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=17">Samsung 990 Pro 2TB NVMe SSD</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Samsung_MZ-V9P4T0_(Samsung_990_PRO_4TB)_20250226_002.png">Samsung MZ-V9P4T0 (Samsung 990 PRO 4TB) 20250226 002</a></td>
						<td>PantheraLeo1359531</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=18">WD Black SN850X 1TB NVMe SSD</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Western_Digital_SN850X_NVME_solid_state_drive_8TB_front_side.jpg">Western Digital SN850X NVME solid state drive 8TB front side</a></td>
						<td>4300streetcar</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=19">Crucial P3 Plus 4TB NVMe SSD</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Crucial_CT20000P3PSSD8_20240302_004_OK_corr02_Kopie.jpg">Crucial CT20000P3PSSD8 20240302 004 OK corr02 Kopie</a></td>
						<td>PantheraLeo1359531</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=20">Seagate BarraCuda 4TB Hard Drive</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Seagate_BarraCuda_Compute_2TB_3.5-inch_SATA_HDD_-_top_view.jpg">Seagate BarraCuda Compute 2TB 3.5-inch SATA HDD - top view</a></td>
						<td>ITEagle Europe - Sebastiaan Broekhoven</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=21">Corsair RM850e 850W Gold</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Corsair_CX600M_5_2019-05-06.jpg">Corsair CX600M 5 2019-05-06</a></td>
						<td>FASTILY</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=22">Seasonic Focus GX-750 750W Gold</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Seasonic_PSU_boxes_at_WirForce_Shop_20221105.jpg">Seasonic PSU boxes at WirForce Shop 20221105</a></td>
						<td>Solomon203</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=23">be quiet! Pure Power 12 M 1000W</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Be_quiet!_Straight_Power_12_1200W_20240405_HOF1650-HDR_RAW-Export_000105.png">Be quiet! Straight Power 12 1200W 20240405 HOF1650-HDR RAW-Export 0…</a></td>
						<td>PantheraLeo1359531</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=24">EVGA 600 BR 600W Bronze</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:ATX_PS_downside2.jpg">ATX PS downside2</a></td>
						<td>Baran Ivo</td>
						<td>Public domain</td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=25">Fractal Design North</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Fractal_Design_Focus_G.jpg">Fractal Design Focus G</a></td>
						<td>Tiia Monto</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=26">Lian Li O11 Dynamic EVO</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:PC-Geh%C3%A4use_%22Lian_Li_O11_Dynamic_Evo_XL%22_(der8auer-Edition)_20240407_HOF1986-HDR-1_RAW-Export_000213.png">PC-Gehäuse &quot;Lian Li O11 Dynamic Evo XL&quot; (der8auer-Edition) 20240407…</a></td>
						<td>PantheraLeo1359531</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=27">NZXT H5 Flow</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:NZXT_H500i_case_empty_10-13-2018.jpg">NZXT H500i case empty 10-13-2018</a></td>
						<td>Saucy</td>
						<td><a href="https://creativecommons.org/licenses/by/4.0" rel="license">CC BY 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=28">Corsair 4000D Airflow</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:ATX_computer_case_-_left_-_2018-05-18.jpg">ATX computer case - left - 2018-05-18</a></td>
						<td>Bretwa</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=29">Thermalright Peerless Assassin 120 SE</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:CPU_cooler_Thermalright_Le_Grand_Macho_RT_installed_into_computer_case_-_2018-05-20.jpg">CPU cooler Thermalright Le Grand Macho RT installed into computer c…</a></td>
						<td>Bretwa</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=30">Noctua NH-D15 chromax.black</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:NH-D15_with_black_fans.jpg">NH-D15 with black fans</a></td>
						<td>Kaleb Kloppe</td>
						<td><a href="https://creativecommons.org/licenses/by/2.0" rel="license">CC BY 2.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=31">Arctic Liquid Freezer III 360</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Enermax_Liqtech_TR4_II_360_without_fans.jpg">Enermax Liqtech TR4 II 360 without fans</a></td>
						<td>Александр Мотин</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=32">Arctic P12 PWM PST Fan 5-Pack</a></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:Arctic_P12_Pro_A-RGB.jpg">Arctic P12 Pro A-RGB</a></td>
						<td>Chaddy</td>
						<td><a href="https://creativecommons.org/licenses/by-sa/4.0" rel="license">CC BY-SA 4.0</a></td>
					</tr>
					<tr>
						<td><a href="product.jsp?id=1">AMD Ryzen 7 9800X3D</a><br><span class="muted">Second photo, stored in the database</span></td>
						<td><a href="https://commons.wikimedia.org/wiki/File:AMD_Ryzen_7000-Serie_-_Der_ultimative_CPU_und_Mainboard_Vergleich_(Memory_PC)_13.png">AMD Ryzen 7000-Serie - Der ultimative CPU und Mainboard Vergleich (…</a></td>
						<td>Memory PC</td>
						<td><a href="https://creativecommons.org/licenses/by/3.0" rel="license">CC BY 3.0</a></td>
					</tr>
				</tbody>
			</table>
		</div>
	</section>
</main>

<%@ include file="footer.jsp" %>

</body>
</html>
