"""
Tests for the unauthenticated /franks-videos route.

It skips the session check, so it must serve the numbered films and their
pictures and nothing else from the photo store.
"""

import pytest
from fastapi.testclient import TestClient

import src.aopservermain as server
from src.aopservermain import app

client = TestClient(app, raise_server_exceptions=False)

FILM = "012 - Sue's party, Whitby.mp4"
PICTURE = "012 - Sue's party, Whitby.jpg"


@pytest.fixture
def films_dir(tmp_path, monkeypatch):
    month = tmp_path / '2026-04'
    (month / 'thumbnails').mkdir(parents=True)
    (month / FILM).write_bytes(b'0123456789')
    (month / 'thumbnails' / PICTURE).write_bytes(b'picture')
    # Ordinary photos and videos sharing the month stay private.
    (month / '20260426_185503.mp4').write_bytes(b'private')
    (month / 'thumbnails' / '20260426_185503.jpg').write_bytes(b'private')
    monkeypatch.setattr(server, 'FRANKS_FILMS_DIR', str(month))
    return month


def test_film_is_served_without_a_session(films_dir):
    response = client.get('/franks-videos/012.mp4')
    assert response.status_code == 200
    assert response.content == b'0123456789'
    assert response.headers['content-type'] == 'video/mp4'


def test_picture_comes_from_thumbnails(films_dir):
    response = client.get('/franks-videos/012.jpg')
    assert response.status_code == 200
    assert response.content == b'picture'


def test_part_of_a_film_can_be_requested(films_dir):
    # Seeking, and playing at all on an iPhone, depend on this.
    response = client.get('/franks-videos/012.mp4',
                          headers={'Range': 'bytes=2-4'})
    assert response.status_code == 206
    assert response.content == b'234'


@pytest.mark.parametrize('name', [
    '099.mp4',                # no such film
    '12.mp4',                 # not three digits
    '202.mp4',                # leading digits of a private file's name
    '20260426_185503.mp4',
    '20260426_185503.jpg',
    '012.txt',
    '012.MP4',
    '...mp4',
])
def test_nothing_else_is_served(films_dir, name):
    assert client.get(f'/franks-videos/{name}').status_code == 404


def test_missing_month_is_404(tmp_path, monkeypatch):
    monkeypatch.setattr(server, 'FRANKS_FILMS_DIR', str(tmp_path / 'absent'))
    assert client.get('/franks-videos/012.mp4').status_code == 404
