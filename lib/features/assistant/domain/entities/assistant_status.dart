import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

enum AssistantAnimationState { 
  passive, 
  activeListening, 
  thinking, 
  responding, 
  error, 
  success, 
  locked,
  dormant 
}

class AssistantStatus extends Equatable {
  final bool isVisible;
  final AssistantAnimationState animationState;
  final Offset position;
  final String? message;
  final bool isDormant; // True when waiting for wake word
  final bool isSilentListening; // True when listening for wake words in background (like Hey Google)
  final bool isStopped; // True when completely stopped (user said "stop" or tapped button)
  final bool showPinInput; 
  final String? secureHint;
  final bool isPanelOpen;

  const AssistantStatus({
    this.isVisible = true,
    this.animationState = AssistantAnimationState.passive,
    this.position = const Offset(300, 600), // Approximate bottom-right
    this.message,
    this.isDormant = false,
    this.isSilentListening = false,
    this.isStopped = true, // Default to stopped (passive)
    this.showPinInput = false,
    this.secureHint,
    this.isPanelOpen = false,
  });

  AssistantStatus copyWith({
    bool? isVisible,
    AssistantAnimationState? animationState,
    Offset? position,
    String? message,
    bool? isDormant,
    bool? isSilentListening,
    bool? isStopped,
    bool? showPinInput,
    String? secureHint,
    bool? isPanelOpen,
  }) {
    return AssistantStatus(
      isVisible: isVisible ?? this.isVisible,
      animationState: animationState ?? this.animationState,
      position: position ?? this.position,
      message: message ?? this.message,
      isDormant: isDormant ?? this.isDormant,
      isSilentListening: isSilentListening ?? this.isSilentListening,
      isStopped: isStopped ?? this.isStopped,
      showPinInput: showPinInput ?? this.showPinInput,
      secureHint: secureHint ?? this.secureHint,
      isPanelOpen: isPanelOpen ?? this.isPanelOpen,
    );
  }
  
  @override
  List<Object?> get props => [
    isVisible, animationState, position, message, 
    isDormant, isSilentListening, isStopped,
    showPinInput, secureHint, isPanelOpen
  ];
}
