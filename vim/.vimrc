" ============================================================================
" Navigation-Focused .vimrc (RTL / VCS / C — Zero Plugins)
" ============================================================================
"   <Space>1..6 / 0   Highlight word under cursor in 6 colors / clear all
"   <Space><Space>    Clear search highlight
"   <Space>+          Toggle cursorline + cursorcolumn crosshair
"   <Space>?          Toggle cheatsheet sidebar (~/.cheatsheet.txt)
"   <Space>a          [C/C++] Switch between .c/.cpp and .h/.hpp
"   :VcsLog [file]    Jump to VCS/UVM/SVA errors via Quickfix (]q / [q)
"   :Filter <regex>   Slice matching lines into a scratch split
"   Ctrl-h/j/k/l      Move between split windows
"   % / gf / Ctrl-]   Jump SV blocks / go to file ($ENV & +incdir+) / tag
" ============================================================================

set nocompatible
filetype plugin on
syntax enable
let mapleader = " "

" --- Orientation (Where Am I?) ---
set background=dark
set t_Co=256
silent! colorscheme desert

set number scrolloff=5 sidescrolloff=5 showmatch
set hidden wildmenu wildmode=longest:full,full
set splitright splitbelow mouse=a
set backspace=indent,eol,start

set cursorline cursorcolumn
function! s:ApplyHighlights()
  highlight CursorLine   cterm=NONE ctermbg=239 guibg=#4e4e4e
  highlight CursorColumn cterm=NONE ctermbg=239 guibg=#4e4e4e
  highlight HiColor1 ctermbg=Yellow  ctermfg=Black guibg=#f9e2af guifg=#000000
  highlight HiColor2 ctermbg=Cyan    ctermfg=Black guibg=#89dceb guifg=#000000
  highlight HiColor3 ctermbg=Green   ctermfg=Black guibg=#a6e3a1 guifg=#000000
  highlight HiColor4 ctermbg=Magenta ctermfg=Black guibg=#f5c2e7 guifg=#000000
  highlight HiColor5 ctermbg=Red     ctermfg=Black guibg=#f38ba8 guifg=#000000
  highlight HiColor6 ctermbg=Blue    ctermfg=Black guibg=#89b4fa guifg=#000000
endfunction
call s:ApplyHighlights()

augroup CrosshairAndColors
  autocmd!
  autocmd ColorScheme * call s:ApplyHighlights()
augroup END

" --- Word Highlighting (<Space>1..6 / 0) & Search Clear ---
let s:hi_ids = {}
function! s:HighlightWord(slot)
  let l:word = expand('<cword>')
  if empty(l:word)
    return
  endif
  if has_key(s:hi_ids, a:slot)
    silent! call matchdelete(s:hi_ids[a:slot])
    unlet s:hi_ids[a:slot]
  endif
  let s:hi_ids[a:slot] = matchadd('HiColor' . a:slot, '\<' . escape(l:word, '\.*$^~[]') . '\>')
endfunction

function! s:ClearHighlights()
  for l:id in values(s:hi_ids)
    silent! call matchdelete(l:id)
  endfor
  let s:hi_ids = {}
endfunction

for s:i in range(1, 6)
  execute printf('nnoremap <silent> <leader>%d :call <SID>HighlightWord(%d)<CR>', s:i, s:i)
endfor
nnoremap <silent> <leader>0 :call <SID>ClearHighlights()<CR>
nnoremap <silent> <leader><leader> :nohlsearch<CR>

" --- C/C++ Header/Source Switcher (<Space>a) ---
function! s:SwitchSourceHeader()
  let l:ext = expand('%:e')
  let l:root = expand('%:r')
  let l:is_src = index(['c', 'cc', 'cpp', 'cxx'], l:ext) >= 0
  let l:exts = l:is_src ? ['h', 'hpp', 'hh'] : ['c', 'cpp', 'cc']
  for l:e in l:exts
    if filereadable(l:root . '.' . l:e)
      execute 'edit ' . fnameescape(l:root . '.' . l:e)
      return
    endif
    let l:found = findfile(expand('%:t:r') . '.' . l:e, '.;,../include,../src')
    if !empty(l:found)
      execute 'edit ' . fnameescape(l:found)
      return
    endif
  endfor
  echo 'Matching header/source not found'
endfunction
nnoremap <silent> <leader>a :call <SID>SwitchSourceHeader()<CR>

" --- Fast Error & Log Navigation (VCS / UVM / SVA) ---
command! -nargs=? -complete=file VcsLog call s:LoadVcsLog(<q-args>)
function! s:LoadVcsLog(logfile)
  let l:target = empty(a:logfile) ? expand('%') : a:logfile
  if empty(l:target)
    echo 'No log file specified or open'
    return
  endif
  let l:old_efm = &l:errorformat
  try
    let &l:errorformat  = '%+GUVM_ERROR %f(%l) @ %.%#,%+GUVM_FATAL %f(%l) @ %.%#,'
    let &l:errorformat .= '%+G"%f"\, %l: %.%# failed at %.%#,%EError-%m,%EFatal-%m,'
    let &l:errorformat .= '%Z%\s%#"%f"\, %l: %m,%Z%\s%#%f\, %l,%Z$,%-C%.%#,%-G%.%#'
    execute 'cfile ' . fnameescape(l:target)
  finally
    let &l:errorformat = l:old_efm
  endtry
  let l:qf = getqflist()
  for l:item in l:qf
    let l:item.type = 'E'
  endfor
  call setqflist(l:qf, 'r')
  copen
endfunction

command! -nargs=1 Filter call s:FilterBuffer(<q-args>)
function! s:FilterBuffer(pat)
  let l:lines = filter(getline(1, '$'), 'v:val =~# a:pat')
  if empty(l:lines)
    echo 'No matches for: ' . a:pat
    return
  endif
  new
  setlocal buftype=nofile bufhidden=wipe noswapfile nowrap
  call setline(1, l:lines)
endfunction

" --- Large Log Speed (> 10 MB) ---
augroup LargeFile
  autocmd!
  autocmd BufReadPre * if getfsize(expand("<afile>")) > 10485760
        \ | let b:large_file = 1
        \ | setlocal noswapfile noundofile nowrap foldmethod=manual syntax=OFF nocursorline nocursorcolumn
        \ | endif
augroup END

" --- Split, Quickfix, Diff & Cheatsheet Navigation ---
if &diff
  set diffopt+=iwhite,vertical
  if has('patch-8.1.0360')
    set diffopt+=internal,algorithm:patience
  endif
endif

nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
nnoremap <silent> ]q :cnext<CR>zz
nnoremap <silent> [q :cprev<CR>zz
nnoremap <silent> <leader>+ :setlocal cursorline! cursorcolumn!<CR>

function! s:ToggleCheatsheet()
  let l:sheet = expand('~/.cheatsheet.txt')
  if !filereadable(l:sheet)
    echo 'Not found: ' . l:sheet
    return
  endif
  let l:win = bufwinnr(l:sheet)
  if l:win != -1
    execute l:win . 'wincmd c'
  else
    execute 'botright 46vsplit ' . fnameescape(l:sheet)
    setlocal readonly nomodifiable nowrap nonumber nocursorline nocursorcolumn winfixwidth bufhidden=wipe
    nnoremap <buffer> <silent> q :close<CR>
    wincmd p
  endif
endfunction
nnoremap <silent> <leader>? :call <SID>ToggleCheatsheet()<CR>
