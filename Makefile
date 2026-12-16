CXX = g++
CXXFLAGS = -std=c++17 -Wall -Wextra
LDLIBS = -lpqxx -lpq

library: main.cpp
	$(CXX) $(CXXFLAGS) main.cpp -o library $(LDLIBS)

clean:
	rm -f library
