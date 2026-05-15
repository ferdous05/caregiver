import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';

class ImprovementGraphPage extends StatefulWidget {
  const ImprovementGraphPage({super.key});

  @override
  State<ImprovementGraphPage> createState() =>
      _ImprovementGraphPageState();
}

class _ImprovementGraphPageState
    extends State<ImprovementGraphPage> {

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  List<FlSpot> spots = [];

  String userName = "Unknown User";
  String uid = "";

  bool isLoading = true;

  double maxY = 10;
  double latestScore = 0;

  @override
  void initState() {
    super.initState();
    loadGraphData();
  }

  Future<void> loadGraphData() async {

    try {

      final user = _auth.currentUser;

      if (user == null) {

        setState(() {
          isLoading = false;
        });

        return;
      }

      uid = user.uid;

      /// USER DATA
      final userDoc = await _firestore
          .collection("users")
          .doc(uid)
          .get();

      print(userDoc.data());

      if (userDoc.exists) {

        final data = userDoc.data();

        userName =
            data?["name"] ??
                data?["Name"] ??
                data?["username"] ??
                data?["fullName"] ??
                "Unknown User";
      }

      /// DAILY REPORTS
      final query = await _firestore
          .collection("autism_daily_report")
          .where("uid", isEqualTo: uid)
          .get();

      List<FlSpot> loadedSpots = [];

      double highest = 0;

      for (int i = 0; i < query.docs.length; i++) {

        final data = query.docs[i].data();

        double score = 0;

        if (data["total_score"] != null) {
          score =
              (data["total_score"] as num)
                  .toDouble();
        }

        if (score > highest) {
          highest = score;
        }

        latestScore = score;

        loadedSpots.add(
          FlSpot(
            i.toDouble(),
            score,
          ),
        );
      }

      setState(() {

        spots = loadedSpots;

        maxY = highest < 5
            ? 5
            : highest + 5;

        isLoading = false;
      });

    } catch (e) {

      print("GRAPH ERROR = $e");

      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {

    return Scaffold(

      backgroundColor:
      const Color(0xFFF4F7FE),

      body: SafeArea(

        child: isLoading

            ? const Center(
          child:
          CircularProgressIndicator(),
        )

            : SingleChildScrollView(

          padding:
          const EdgeInsets.all(20),

          child: Column(

            crossAxisAlignment:
            CrossAxisAlignment.start,

            children: [

              /// HEADER
              Row(

                mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,

                children: [

                  Column(

                    crossAxisAlignment:
                    CrossAxisAlignment
                        .start,

                    children: [

                      const Text(
                        "Improvement",
                        style: TextStyle(
                          fontSize: 32,
                          fontWeight:
                          FontWeight.bold,
                          color:
                          Color(0xFF1A237E),
                        ),
                      ),

                      const SizedBox(
                          height: 5),

                      Text(
                        userName,
                        style: TextStyle(
                          color: Colors
                              .grey.shade700,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),

                  Container(

                    padding:
                    const EdgeInsets.all(
                        15),

                    decoration:
                    BoxDecoration(

                      color: Colors.white,

                      borderRadius:
                      BorderRadius.circular(
                          20),

                      boxShadow: [

                        BoxShadow(
                          color: Colors.black
                              .withOpacity(
                              0.05),
                          blurRadius: 10,
                        ),
                      ],
                    ),

                    child: const Icon(
                      Icons
                          .auto_graph_rounded,
                      size: 32,
                      color:
                      Color(0xFF1976D2),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              /// STATS CARD
              Container(

                width: double.infinity,

                padding:
                const EdgeInsets.all(25),

                decoration:
                BoxDecoration(

                  gradient:
                  const LinearGradient(

                    colors: [
                      Color(0xFF1976D2),
                      Color(0xFF42A5F5),
                    ],

                    begin:
                    Alignment.topLeft,

                    end: Alignment
                        .bottomRight,
                  ),

                  borderRadius:
                  BorderRadius.circular(
                      30),

                  boxShadow: [

                    BoxShadow(
                      color: Colors.blue
                          .withOpacity(0.3),
                      blurRadius: 20,
                      offset:
                      const Offset(0, 12),
                    ),
                  ],
                ),

                child: Column(

                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [

                    const Text(
                      "Latest Progress",
                      style: TextStyle(
                        color:
                        Colors.white70,
                        fontSize: 16,
                      ),
                    ),

                    const SizedBox(
                        height: 15),

                    Row(
                      children: [

                        Text(
                          latestScore
                              .toStringAsFixed(
                              1),

                          style:
                          const TextStyle(
                            color:
                            Colors.white,
                            fontSize: 42,
                            fontWeight:
                            FontWeight
                                .bold,
                          ),
                        ),

                        const SizedBox(
                            width: 10),

                        Container(

                          padding:
                          const EdgeInsets
                              .symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),

                          decoration:
                          BoxDecoration(

                            color: Colors
                                .white
                                .withOpacity(
                                0.2),

                            borderRadius:
                            BorderRadius
                                .circular(
                                20),
                          ),

                          child:
                          const Row(
                            children: [

                              Icon(
                                Icons
                                    .trending_up,
                                color:
                                Colors.white,
                                size: 18,
                              ),

                              SizedBox(
                                  width: 5),

                              Text(
                                "Improving",
                                style:
                                TextStyle(
                                  color: Colors
                                      .white,
                                  fontWeight:
                                  FontWeight
                                      .bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(
                        height: 20),

                    Text(
                      "UID: $uid",
                      style:
                      const TextStyle(
                        color:
                        Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              /// GRAPH CARD
              Container(

                padding:
                const EdgeInsets.all(20),

                decoration:
                BoxDecoration(

                  color: Colors.white,

                  borderRadius:
                  BorderRadius.circular(
                      30),

                  boxShadow: [

                    BoxShadow(
                      color: Colors.black
                          .withOpacity(
                          0.05),
                      blurRadius: 20,
                      offset:
                      const Offset(0, 10),
                    ),
                  ],
                ),

                child: Column(

                  crossAxisAlignment:
                  CrossAxisAlignment.start,

                  children: [

                    Row(

                      mainAxisAlignment:
                      MainAxisAlignment
                          .spaceBetween,

                      children: [

                        const Text(
                          "Progress Analytics",
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight:
                            FontWeight.bold,
                            color:
                            Color(0xFF1A237E),
                          ),
                        ),

                        Container(

                          padding:
                          const EdgeInsets
                              .symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),

                          decoration:
                          BoxDecoration(
                            color:
                            const Color(
                                0xFFE3F2FD),

                            borderRadius:
                            BorderRadius
                                .circular(
                                15),
                          ),

                          child:
                          const Text(
                            "Live",
                            style:
                            TextStyle(
                              color:
                              Color(
                                  0xFF1976D2),
                              fontWeight:
                              FontWeight
                                  .bold,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 30),

                    SizedBox(

                      height: 320,

                      child: spots.isEmpty

                          ? const Center(
                        child: Text(
                          "No Data Found",
                          style:
                          TextStyle(
                            fontSize:
                            18,
                            fontWeight:
                            FontWeight
                                .bold,
                          ),
                        ),
                      )

                          : LineChart(

                        LineChartData(

                          minX: 0,

                          maxX: spots
                              .length
                              .toDouble() -
                              1,

                          minY: 0,

                          maxY: maxY,

                          backgroundColor:
                          Colors
                              .transparent,

                          gridData:
                          FlGridData(

                            show: true,

                            drawVerticalLine:
                            false,

                            horizontalInterval:
                            2,

                            getDrawingHorizontalLine:
                                (value) {

                              return FlLine(
                                color: Colors
                                    .grey
                                    .withOpacity(
                                    0.12),
                                strokeWidth:
                                1,
                              );
                            },
                          ),

                          borderData:
                          FlBorderData(
                            show: false,
                          ),

                          titlesData:
                          FlTitlesData(

                            topTitles:
                            const AxisTitles(
                              sideTitles:
                              SideTitles(
                                showTitles:
                                false,
                              ),
                            ),

                            rightTitles:
                            const AxisTitles(
                              sideTitles:
                              SideTitles(
                                showTitles:
                                false,
                              ),
                            ),

                            leftTitles:
                            AxisTitles(

                              sideTitles:
                              SideTitles(

                                showTitles:
                                true,

                                reservedSize:
                                35,

                                getTitlesWidget:
                                    (
                                    value,
                                    meta) {

                                  return Text(
                                    value
                                        .toInt()
                                        .toString(),

                                    style:
                                    TextStyle(
                                      color: Colors
                                          .grey
                                          .shade600,
                                      fontSize:
                                      12,
                                    ),
                                  );
                                },
                              ),
                            ),

                            bottomTitles:
                            AxisTitles(

                              sideTitles:
                              SideTitles(

                                showTitles:
                                true,

                                interval:
                                1,

                                getTitlesWidget:
                                    (
                                    value,
                                    meta) {

                                  return Padding(

                                    padding:
                                    const EdgeInsets
                                        .only(
                                        top:
                                        10),

                                    child: Text(

                                      "Day ${value.toInt() + 1}",

                                      style:
                                      TextStyle(
                                        color: Colors
                                            .grey
                                            .shade700,
                                        fontSize:
                                        11,
                                        fontWeight:
                                        FontWeight
                                            .w500,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),

                          lineBarsData: [

                            LineChartBarData(

                              spots: spots,

                              isCurved:
                              true,

                              curveSmoothness:
                              0.35,

                              gradient:
                              const LinearGradient(
                                colors: [
                                  Color(
                                      0xFF1976D2),
                                  Color(
                                      0xFF42A5F5),
                                  Color(
                                      0xFF7C4DFF),
                                ],
                              ),

                              barWidth: 5,

                              isStrokeCapRound:
                              true,

                              dotData:
                              FlDotData(

                                show: true,

                                getDotPainter:
                                    (
                                    spot,
                                    percent,
                                    barData,
                                    index) {

                                  return FlDotCirclePainter(

                                    radius: 5,

                                    color: Colors
                                        .white,

                                    strokeWidth:
                                    4,

                                    strokeColor:
                                    const Color(
                                        0xFF1976D2),
                                  );
                                },
                              ),

                              belowBarData:
                              BarAreaData(

                                show: true,

                                gradient:
                                LinearGradient(

                                  begin:
                                  Alignment
                                      .topCenter,

                                  end:
                                  Alignment
                                      .bottomCenter,

                                  colors: [

                                    const Color(
                                        0xFF42A5F5)
                                        .withOpacity(
                                        0.4),

                                    Colors.blue
                                        .withOpacity(
                                        0.02),
                                  ],
                                ),
                              ),
                            ),
                          ],

                          lineTouchData:
                          LineTouchData(

                            touchTooltipData:
                            LineTouchTooltipData(

                              getTooltipColor:
                                  (
                                  touchedSpot) =>
                              const Color(
                                  0xFF1A237E),

                              getTooltipItems:
                                  (spots) {

                                return spots.map(
                                      (
                                      spot) {

                                    return LineTooltipItem(

                                      "Score\n${spot.y.toStringAsFixed(1)}",

                                      const TextStyle(
                                        color: Colors
                                            .white,
                                        fontWeight:
                                        FontWeight
                                            .bold,
                                      ),
                                    );
                                  },
                                ).toList();
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              /// FOOTER
              Container(

                width:
                double.infinity,

                padding:
                const EdgeInsets.all(18),

                decoration:
                BoxDecoration(

                  color: Colors.white,

                  borderRadius:
                  BorderRadius.circular(
                      25),
                ),

                child: Row(
                  children: [

                    Container(

                      padding:
                      const EdgeInsets.all(
                          12),

                      decoration:
                      BoxDecoration(
                        color: Colors.green
                            .withOpacity(0.1),

                        borderRadius:
                        BorderRadius
                            .circular(15),
                      ),

                      child: const Icon(
                        Icons.favorite,
                        color: Colors.green,
                      ),
                    ),

                    const SizedBox(
                        width: 15),

                    const Expanded(
                      child: Text(
                        "Daily reports are helping track behavioral improvement effectively.",
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}