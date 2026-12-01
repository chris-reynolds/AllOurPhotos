"""
Tests for signing in, and for which routes insist on it.

None of these need rows in the database: the queries are replaced where a test
gets far enough to make one.
"""

import json
import re

import pytest
from fastapi.routing import APIRoute
from fastapi.testclient import TestClient
from PIL import Image

import src.aopservermain as server
from src.aopservermain import app, make_ticket, ticket_session_id

# Everything else must refuse a caller who has not signed in.  Adding to this
# list opens a route to the whole internet.
PUBLIC_ROUTES = {
    '/version',
    '/favicon.ico',
    '/ses/{user}/{password}/{source}',
    '/public/{name:path}',
    '/franks-videos/{number}.{extension}',
}

PROTECTED_GETS = sorted(
    route.path for route in app.routes
    if isinstance(route, APIRoute) and 'GET' in route.methods
    and route.path not in PUBLIC_ROUTES)


@pytest.fixture
def client():
    # A new one each time: a TestClient remembers cookies.
    return TestClient(app, raise_server_exceptions=False)


def preserve(jam):
    return {'Preserve': json.dumps({'jam': str(jam)})}


class TestTickets:

    @pytest.mark.parametrize('session_id', [1, 42, 5000, 2**23 - 1])
    def test_round_trip(self, session_id):
        assert ticket_session_id(make_ticket(session_id)) == session_id

    @pytest.mark.parametrize('session_id', [1, 5000, 2**23 - 1])
    def test_ticket_is_a_positive_number_the_apps_can_parse(self, session_id):
        assert 0 < make_ticket(session_id) < 2**63

    @pytest.mark.parametrize('forged', [0, -1, 1, 42, 5000, 2**23, 2**63, 10**40])
    def test_made_up_numbers_are_refused(self, forged):
        assert ticket_session_id(forged) is None

    def test_a_ticket_cannot_be_moved_to_another_session(self):
        assert ticket_session_id(make_ticket(42) + 1) is None

    def test_a_ticket_dies_when_the_server_restarts(self, monkeypatch):
        ticket = make_ticket(42)
        monkeypatch.setattr(server, 'SESSION_KEY', b'another start')
        assert ticket_session_id(ticket) is None

    @pytest.mark.parametrize('session_id', [0, -1, 2**23])
    def test_an_id_that_does_not_fit_is_an_error(self, session_id):
        with pytest.raises(ValueError):
            make_ticket(session_id)


class TestRoutesNeedASession:

    def test_the_sweep_covers_the_routes_that_were_open(self):
        for path in ('/sessions/', '/snaps/', '/snaps/{id}', '/find/{key}',
                     '/rotate/{angle}/{aPath:path}'):
            assert path in PROTECTED_GETS

    @pytest.mark.parametrize('path', PROTECTED_GETS)
    def test_refused_without_a_session(self, client, path):
        url = re.sub(r'\{[^}]+\}', '1', path)
        assert client.get(url).status_code == 401

    @pytest.mark.parametrize('path', PROTECTED_GETS)
    def test_refused_with_a_bare_session_id(self, client, path):
        url = re.sub(r'\{[^}]+\}', '1', path)
        assert client.get(url, headers=preserve(1)).status_code == 401

    @pytest.mark.parametrize('header', [
        'not json', '5', '[]', '{}', '{"jam": null}', '{"jam": "abc"}',
        '{"jam": Infinity}',
    ])
    def test_malformed_session_is_refused(self, client, header):
        response = client.get('/snaps/', headers={'Preserve': header})
        assert response.status_code == 401

    @pytest.mark.parametrize('route,field', [
        ('upload2', 'myfile'), ('upload_video', 'video')])
    def test_upload_refused_and_nothing_written(
            self, client, tmp_path, monkeypatch, route, field):
        monkeypatch.setattr(server, 'ROOT_DIR', str(tmp_path) + '/')
        response = client.post(
            f'/{route}/2024:01:01 00:00:00/a.jpg/pytest',
            files={field: ('a.jpg', b'data', 'image/jpeg')},
            headers=preserve(1))
        assert response.status_code == 401
        assert list(tmp_path.iterdir()) == []


class TestSigningIn:

    def test_login_issues_a_ticket_rather_than_the_id(self, client, monkeypatch):
        monkeypatch.setattr(server, 'raw_sql',
                            lambda *a, **k: [{'sessionid': 42}])
        jam = client.get('/ses/someone/secret/pytest').json()['jam']
        assert jam != '42'
        assert ticket_session_id(int(jam)) == 42
        assert client.cookies['jam'] == jam
        assert jam in client.cookies['Preserve']

    def test_failed_login_gets_no_ticket(self, client, monkeypatch):
        monkeypatch.setattr(server, 'raw_sql',
                            lambda *a, **k: [{'sessionid': -1}])
        assert client.get('/ses/someone/wrong/pytest').json() == {'jam': '-1'}
        assert 'Preserve' not in client.cookies

    def test_valid_ticket_for_a_deleted_session_is_refused(
            self, client, monkeypatch):
        monkeypatch.setattr(server, 'raw_sql', lambda *a, **k: [])
        response = client.get('/snaps/', headers=preserve(make_ticket(42)))
        assert response.status_code == 401


@pytest.fixture
def signed_in(tmp_path, monkeypatch):
    """A photo folder holding one picture, and headers for a live session."""
    photos = tmp_path / 'photos'
    (photos / '2000-01').mkdir(parents=True)
    Image.new('RGB', (64, 48), 'red').save(photos / '2000-01' / 'a.jpg')
    Image.new('RGB', (64, 48), 'blue').save(tmp_path / 'outside.jpg')
    monkeypatch.setattr(server, 'ROOT_DIR', str(photos) + '/')
    monkeypatch.setattr(server, 'ROTATE_CACHE_DIR', str(photos / 'rotate_temp'))
    monkeypatch.setitem(server.config, 'photos', str(photos) + '/')
    monkeypatch.setattr(server, 'raw_sql',
                        lambda *a, **k: [{'id': 42, 'user_id': 1}])
    return preserve(make_ticket(42))


class TestSignedIn:

    @pytest.mark.parametrize('angle', [0, 90])
    def test_rotate_serves_a_signed_in_user(self, client, signed_in, angle):
        response = client.get(f'/rotate/{angle}/2000-01/a.jpg',
                              headers=signed_in)
        assert response.status_code == 200

    @pytest.mark.parametrize('angle', [0, 90])
    def test_rotate_stays_inside_the_photo_folder(
            self, client, signed_in, angle):
        response = client.get(f'/rotate/{angle}/%2E%2E/outside.jpg',
                              headers=signed_in)
        assert response.status_code == 400

    def test_cookie_from_login_is_enough(self, client, signed_in):
        client.cookies.set('Preserve', signed_in['Preserve'])
        assert client.get('/rotate/90/2000-01/a.jpg').status_code == 200
