int function() {
  int i = 0;
  i += 2;
  i += 5;
  return i - 7;
}

int main() {
  int i = 0;
  i += 2;
  i += 5;
  return i - 7 + function();
}
