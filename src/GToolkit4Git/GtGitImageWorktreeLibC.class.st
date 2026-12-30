"
Linux libc calls for the cross-process image-worktree cache lock. Nonblocking flock runs on the VM thread; open uses O_CLOEXEC so Git subprocesses cannot prolong ownership. No inherited shell lock is trusted.
"
Class {
	#name : #GtGitImageWorktreeLibC,
	#superclass : #LibC,
	#category : #'GToolkit4Git-Model'
}

{ #category : #ffi }
GtGitImageWorktreeLibC >> errnoPointer [
	^ self ffiCall: #(int #* __errno_location #(void)).
]

{ #category : #accessing }
GtGitImageWorktreeLibC >> errorNumber [
	^ self errnoPointer signedLongAt: 1.
]

{ #category : #ffi }
GtGitImageWorktreeLibC >> flock: descriptor operation: operation [
	^ self ffiCall: #(int flock #(int descriptor #, int operation)).
]

{ #category : #ffi }
GtGitImageWorktreeLibC >> open: path flags: flags mode: mode [
	^ self ffiCall: #(int open #(char #* path #, int flags #, uint mode)).
]
