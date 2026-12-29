enum CardStatus { planned, inProgress, done }

extension CardStatusInfo on CardStatus {
  String get title {
    switch (this) {
      case CardStatus.planned:
        return 'Запланировано';
      case CardStatus.inProgress:
        return 'В работе';
      case CardStatus.done:
        return 'Готово';
    }
  }
}